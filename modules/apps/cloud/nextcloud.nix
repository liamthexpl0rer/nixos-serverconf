{
  flake.modules.nixos.nextcloud = { config, pkgs, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # SMTP mail configuration
        "mail/smtp/username" = { };
        "mail/smtp/password" = { };

        # Nextcloud secrets
        "nextcloud/adminpass" = { owner = "nextcloud"; };
      };
    };

    # Configuration
    services.nextcloud = {
      enable = true;
      package = pkgs.nextcloud33;
      hostName = config.my.nextcloud.domain;

      # Auto updates
      autoUpdateApps = {
        enable = true;
        startAt = "05:00:00";
      };

      # Nextcloud Apps
      extraApps = with config.services.nextcloud.package.packages.apps; {
        inherit user_oidc contacts groupfolders;

        attendance = pkgs.fetchNextcloudApp {
          url = "https://github.com/luflow/attendance/releases/download/v1.39.1/attendance.tar.gz";
          sha256 = "dAVjb9OaYbpQraLX9y47AcOJUL3efeLBnKlbPAYrJn0=";
          license = "agpl3Only";
        };
      };

      # Configuration
      config = {
        # Database
        dbtype = "pgsql";
        dbhost = "/var/run/postgresql";
        dbname = "nextcloud";

        # User
        adminuser = "admin";
        adminpassFile = config.sops.secrets."nextcloud/adminpass".path;
      };
      phpOptions = {
        "opcache.interned_strings_buffer" = "16";
        "opcache.memory_consumption" = "256";
      };

      settings = {
        # General settings
        log_type = "file";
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

    # Ensure that everything is prepared before installing nextcloud
    systemd.services =  {
      nextcloud-setup = {
        after = [
          "postgresql.service"
          "postgresql-setup.service"
        ];
        requires = [ "postgresql.service" ];
        serviceConfig.ExecStartPre = [
            "${pkgs.bash}/bin/bash -c 'until ${pkgs.postgresql}/bin/pg_isready -h /var/run/postgresql; do sleep 1; done'"
        ];
      };
      nextcloud-cron = {
        after = [ "nextcloud-setup.service" ];
        requires = [ "nextcloud-setup.service" ];
      };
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

        services.nextcloud.loadbalancer.servers = [{ url = "http://127.0.0.1:8889"; }];
      };
    };
  };
}