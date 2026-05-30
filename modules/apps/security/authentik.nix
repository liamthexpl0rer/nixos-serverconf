{
  # Needs testing! It seems, that data is stored in /var/lib/authentik and cannot be changed to /opt/apps/authentik
  flake.modules.nixos.authentik = { inputs, config, ... }: {
    imports = [
      inputs.authentik-nix.nixosModules.default
    ];

    # SOPS secrets
    sops = {
      secrets = {
        # SMTP mail
        "mail/smtp/username" = { };
        "mail/smtp/password" = { };

        # Authentik
        "authentik/secret" = { };
        "authentik/postgresql/password" = { };
      };
      # Environment file
      templates."authentik.env" = {
        owner = "authentik";
        content = ''
          AUTHENTIK_EMAIL__FROM=${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}
          AUTHENTIK_EMAIL__HOST=${config.my.mail.smtp.host}
          AUTHENTIK_EMAIL__PASSWORD=${config.sops.placeholder."mail/smtp/password"}
          AUTHENTIK_EMAIL__PORT=${toString config.my.mail.smtp.port}
          AUTHENTIK_EMAIL__TIMEOUT=10
          AUTHENTIK_EMAIL__USERNAME=${config.sops.placeholder."mail/smtp/username"}
          AUTHENTIK_EMAIL__USE_SSL=false
          AUTHENTIK_EMAIL__USE_TLS=true
          AUTHENTIK_DISABLE_STARTUP_ANALYTICS=true
          AUTHENTIK_ERROR_REPORTING__ENABLED=false
          AUTHENTIK_POSTGRESQL__HOST=127.0.0.1
          AUTHENTIK_POSTGRESQL__NAME=authentik
          AUTHENTIK_POSTGRESQL__PASSWORD=${config.sops.placeholder."authentik/postgresql/password"}
          AUTHENTIK_POSTGRESQL__USER=authentik
          AUTHENTIK_POSTGRESQL__SSLMODE=prefer
          AUTHENTIK_SECRET_KEY=${config.sops.placeholder."authentik/secret"}
        '';
      };
    };

    # Configuration
    services.authentik = {
      enable = true;
      environmentFile = "${config.sops.templates."authentik.env".path}";
    };

    # Postgres Configuration
    services.postgresql = {
      enable = true;

      ensureUsers = [{ name = "authentik"; ensureDBOwnership = true; }];
      ensureDatabases = [ "authentik" ];
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        # Authentik router
        routers.authentik = {
          service = "authentik";
          entrypoints = "websecure";
          rule = "Host(`${config.my.authentik.domain}`)";
          tls.certresolver = "letsencrypt";
        };

        # Authentik service
        services.authentik.loadbalancer.servers = [{ url = "http://localhost:9000"; }];
      };
    };
  };
}