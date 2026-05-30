{
  flake.modules.nixos.nextcloud = { config, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # SMTP mail configuration
        "mail/smtp/username" = { };
        "mail/smtp/password" = { };

        # Nextcloud configuration
        "nak-nextcloud/postgresql/password" = { };
      };
    };

    # Nextcloud variables
    my = {
      nextcloud.domain = "nak-cloud.test.liamthexpl0rer.de";
      onlyoffice.domain = "nak-office.test.liamthexpl0rer.de";
    };

    # Configuration
    services.nextcloud = {
      enable = true;
      hostName = config.my.nextcloud.domain;

      # Auto updates
      autoUpdateApps = {
        enable = true;
        startAt = "05:00:00";
      };

      # Configuration
      config = {
        # Database
        dbtype = "pgsql";
        dbhost = "127.0.0.1";
        dbname = "nextcloud";
        dbuser = "nextcloud";
        dbpassFile = "${config.sops.secrets."nak-nextcloud/postgresql/password".path}";

        # User
        adminuser = null;
      };

      settings = {
        # General settings
        maintenance_window_start = "1";
        default_phone_region = "DE";
        defaultapp = "dashboard,files,attendance";

        # Web settings
        overwriteprotocol = "https";
        overwritehost = config.my.nextcloud.domain;
        overwrite.cli.url = "https://${config.my.nextcloud.domain}";
        trusted_domains = [
          config.my.nextcloud.domain
          config.my.onlyoffice.domain
        ];
        trusted_proxies = [ "127.0.0.1/24" ];

        # Mail settings
        mail_smtpauth = true;
        mail_smtphost = config.my.mail.smtp.host;
        mail_smtpport = config.my.mail.smtp.port;
        mail_from_address = config.my.mail.smtp.from_address;
        mail_domain = config.my.mail.smtp.from_domain;
      };

      secrets = {
        mail_smtpname = "${config.sops.secrets."mail/smtp/username".path}";
        mail_smtppassword = "${config.sops.secrets."mail/smtp/password".path}";
      };
    };

    # Postgres Configuration
    services.postgresql = {
      enable = true;

      ensureUsers = [{ name = "nextcloud"; ensureDBOwnership = true; }];
      ensureDatabases = [ "nextcloud" ];
    };

    # NGINX Configuration
    services.nginx.virtualHosts."${config.services.nextcloud.hostName}".listen = [ { addr = "127.0.0.1"; port = 8889; } ];

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        routers = {
          nextcloud = {
            service = "nextcloud";
            entrypoints = "websecure";
            rule = "Host(`${config.my.nextcloud.domain}`)";
            tls.certresolver = "letsencrypt";
          };
        };

        services.nextcloud.loadbalancer.servers = [
          { url = "http://127.0.0.1:8889"; }
        ];
      };
    };
  };
}
