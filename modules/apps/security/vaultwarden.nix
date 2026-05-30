{
  flake.modules.nixos.vaultwarden = { config, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # SMTP mail
        "mail/smtp/username" = { };
        "mail/smtp/password" = { };

        # Vaultwarden
        "vaultwarden/admin_token" = { };
      };
      templates."vaultwarden-secrets.env".content = ''
        ADMIN_TOKEN=${config.sops.placeholder."vaultwarden/admin_token"}
        SMTP_PASSWORD=${config.sops.placeholder."mail/smtp/password"}
        SMTP_USERNAME=${config.sops.placeholder."mail/smtp/username"}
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
        SMTP_HOST = config.my.mail.smtp.host;
        SMTP_PORT = config.my.mail.smtp.port;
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
          entrypoints = [ "websecure" ];
          rule = "Host(`${config.my.vaultwarden.domain}`)";
          tls.certresolver = "letsencrypt";
        };

        # Vaultwarden service
        services.vaultwarden.loadbalancer.servers = [
          { url = "http://localhost:${toString config.services.vaultwarden.config.ROCKET_PORT}"; }
        ];
      };
    };
  };
}