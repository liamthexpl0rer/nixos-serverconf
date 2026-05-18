{
  flake.modules.nixos.vaultwarden = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      # SMTP mail
      "mail/smtp/from" = { };
      "mail/smtp/host" = { };
      "mail/smtp/port" = { };
      "mail/smtp/username" = { };
      "mail/smtp/password" = { };

      # Vaultwarden
      "vaultwarden/domain" = { };
      "vaultwarden/database-url" = { };
    };

    services.vaultwarden = {
      enable = true;
      backupDir = "/opt/backup/vaultwarden";
      dbBackend = "postgresql";
      domain = "${config.sops.placeholder."vaultwarden/domain"}";

      config = {
        ROCKET_ADDRESS = "127.0.0.1";
        ROCKET_PORT = 8222;
        DATABASE_URL = "${config.sops.secrets."vaultwarden/database-url"}";
        DOMAIN = "https://${config.sops.secrets."vaultwarden/domain"}";
        RUST_BACKTRACE = 1;
        SIGNUPS_ALLOWED = false;
        SIGNUPS_VERIFY = true;
        SMTP_FROM = "${config.sops.secrets."mail/smtp/from"}";
        SMTP_FROM_NAME = "Vaultwarden";
        SMTP_HOST = "${config.sops.secrets."mail/smtp/host"}";
        SMTP_PASSWORD = "${config.sops.secrets."mail/smtp/password"}";
        SMTP_PORT = "${config.sops.secrets."mail/smtp/port"}";
        SMTP_USERNAME = "${config.sops.secrets."mail/smtp/username"}";
      };
    };

    # Postgres Configuration
    services.postgresql = {
      enable = true;

      ensureUsers = [{ name = "vaultwarden"; ensureDBOwnership = true; }];
      ensureDatabases = [ "vaultwarden" ];
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        # Vaultwarden router
        routers.vaultwarden = {
          service = "vaultwarden";
          entrypoints = "websecure";
          rule = "Host(`${config.sops.secrets."vaultwarden/domain"}`)";
          tls.certresolver = "letsencrypt";
        };

        # Vaultwarden service
        services.vaultwarden.loadbalancer.servers.url = "http://127.0.0.1:8222";
      };
    };
  };
}