{
  flake.modules.nixos.vaultwarden = { config, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # SMTP mail
        "mail/smtp/password" = { };

        # Vaultwarden
        "vaultwarden/admin_token" = { };
      };
      templates."vaultwarden-secrets.env".content = ''
        ADMIN_TOKEN=${config.sops.placeholder."vaultwarden/admin_token"}
        SMTP_PASSWORD=${config.sops.placeholder."mail/smtp/password"}
      '';
    };

    services.vaultwarden = {
      enable = true;
      dbBackend = "postgresql";
      domain = config.my.vaultwarden.domain;
      environmentFile = config.sops.templates."vaultwarden-secrets.env".path;

      config = {
        ROCKET_ADDRESS = "127.0.0.1";
        ROCKET_PORT = 8222;
        DATABASE_URL = "postgresql:///vaultwarden";
        DOMAIN = "https://${config.my.vaultwarden.domain}";
        RUST_BACKTRACE = 1;
        SIGNUPS_ALLOWED = false;
        SIGNUPS_VERIFY = true;
        SMTP_FROM = "${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}";
        SMTP_FROM_NAME = "Vaultwarden";
        SMTP_USERNAME = config.my.mail.smtp.username;
        SMTP_HOST = config.my.mail.smtp.host;
        SMTP_PORT = config.my.mail.smtp.port;
        SMTP_SECURITY = if config.my.mail.smtp.port == 465 then "force_tls" else "starttls";
      };
    };

    # Postgres Configuration
    services.postgresql = {
      enable = true;

      ensureUsers = [
        {
          name = "vaultwarden";
          ensureDBOwnership = true;
        }
      ];
      ensureDatabases = [ "vaultwarden" ];
    };

    # Traefik Proxy
    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        # Vaultwarden router
        routers = {
          vaultwarden-admin = {
            service = "vaultwarden";
            entrypoints = [ "websecure" ];
            priority = 100;
            rule = "Host(`${config.my.vaultwarden.domain}`) && Path(`/admin`)";
            middlewares = [ "authelia@file" ];
          };
          vaultwarden = {
            service = "vaultwarden";
            entrypoints = [ "websecure" ];
            priority = 10;
            rule = "Host(`${config.my.vaultwarden.domain}`) && !PathPrefix(`/admin`)";
          };
        };

        # Vaultwarden service
        services.vaultwarden.loadbalancer.servers = [
          { url = "http://localhost:${toString config.services.vaultwarden.config.ROCKET_PORT}"; }
        ];
      };
    };
  };
}
