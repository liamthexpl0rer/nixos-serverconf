{
  # Work in progress...
  flake.modules.nixos.nextcloud = { config, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # SMTP mail configuration
        "mail/smtp/from" = { };
        "mail/smtp/host" = { };
        "mail/smtp/port" = { };
        "mail/smtp/username" = { };
        "mail/smtp/password" = { };

        # Nextcloud configuration
        "nak-nextcloud/domain" = { };
        "nak-nextcloud/trusted-domains" = { };
        "nak-nextcloud/mail/domain" = { };
        "nak-nextcloud/mail/from-address" = { };
        "nak-nextcloud/postgresql/password" = { };

        # Onlyoffice configuration
        "nak-onlyoffice/domain" = { };
        "nak-onlyoffice/jwt-secret" = { };
      };
    };

    # Configuration
    services.nextcloud = {
      enable = true;
      home = "/opt/apps/nextcloud";
      hostName = "${config.sops.secrets."nak-nextcloud/domain"}";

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
      };
      settings = {
        # General settings
        maintenance_window_start = "1";
        default_phone_region = "DE";
        defaultapp = "dashboard,files,attendance";

        # Web settings
        overwriteprotocol = "https";
        overwritehost = "${config.sops.secrets."nak-nextcloud/domain"}";
        overwrite.cli.url = "https://${config.sops.secrets."nak-nextcloud/domain"}";
        trusted_domains = [
          "${config.sops.secrets."nak-nextcloud/domain"}"
          "${config.sops.secrets."nak-onlyoffice/domain"}"
        ];
        trusted_proxies = [ "127.0.0.1/24" ];

        # Mail settings
        mail_smtpauth = true;
        mail_smtphost = "${config.sops.secrets."mail/smtp/host"}";
        mail_smtpport = "${config.sops.secrets."mail/smtp/port"}";
        mail_smtpname = "${config.sops.secrets."mail/smtp/username"}";
        mail_smtppassword = "${config.sops.secrets."mail/smtp/password"}";
        mail_from_address = "${config.sops.secrets."nak-nextcloud/mail/from_address"}";
        mail_domain = "${config.sops.secrets."nak-nextcloud/mail/domain"}";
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
        # Nextcloud router
        routers.nextcloud = {
          service = "nextcloud";
          entrypoints = "websecure";
          rule = "Host(`${config.sops.secrets."nak-nextcloud/domain"}`)";
          tls.certresolver = "letsencrypt";
        };

        # Nextcloud service
        services.nextcloud.loadbalancer.servers.url = "http://127.0.0.1:8889";
      };
    };
  };
}
