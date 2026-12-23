{
  flake.modules.nixos.vaultwarden = { config, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # SMTP mail
        "mail/smtp/password" = { };

        # Vaultwarden
        "vaultwarden/admin_token" = { };
        "vaultwarden/oidc/client_secret" = { };
        "vaultwarden/oidc/client_secret_digest" = { };
      };
      templates."vaultwarden-secrets.env".content = ''
        ADMIN_TOKEN=${config.sops.placeholder."vaultwarden/admin_token"}
        SMTP_PASSWORD=${config.sops.placeholder."mail/smtp/password"}
        SSO_CLIENT_SECRET=${config.sops.placeholder."vaultwarden/oidc/client_secret"}
      '';
    };

    # OIDC configuration
    services.authelia.instances.main.enable = true;
    my.authelia.oidcClients = [
      {
        client_id = "Yn9R2tEMU2zeDLBU4EnxlilVdzpUsnYqNnfv7DiaTd0lP7vsSih0Knh45gYt4LWz3Msz~oc6";
        client_name = "Vaultwarden";
        client_secret = config.sops.placeholder."vaultwarden/oidc/client_secret_digest";
        token_endpoint_auth_method = "client_secret_basic";
        public = false;
        authorization_policy = "admin_only";
        require_pkce = true;
        pkce_challenge_method = "S256";
        redirect_uris = [ "https://${config.my.vaultwarden.domain}/identity/connect/oidc-signin" ];
        scopes = [
          "openid"
          "profile"
          "email"
          "offline_access"
        ];
        response_types = [ "code" ];
      }
    ];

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

        # Mail
        SMTP_FROM = "${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}";
        SMTP_FROM_NAME = "Vaultwarden";
        SMTP_USERNAME = config.my.mail.smtp.username;
        SMTP_HOST = config.my.mail.smtp.host;
        SMTP_PORT = config.my.mail.smtp.port;
        SMTP_SECURITY = if config.my.mail.smtp.port == 465 then "force_tls" else "starttls";

        # SSO
        SSO_ENABLED = true;
        SSO_AUTHORITY = "https://${config.my.authelia.domain}";
        SSO_SCOPES = "openid profile email offline_access";
        SSO_CLIENT_ID = "Yn9R2tEMU2zeDLBU4EnxlilVdzpUsnYqNnfv7DiaTd0lP7vsSih0Knh45gYt4LWz3Msz~oc6";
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
            entryPoints = [ "websecure" ];
            priority = 100;
            rule = "Host(`${config.my.vaultwarden.domain}`) && Path(`/admin`)";
            middlewares = [ "authelia@file" ];
          };
          vaultwarden = {
            service = "vaultwarden";
            entryPoints = [ "websecure" ];
            priority = 10;
            rule = "Host(`${config.my.vaultwarden.domain}`) && !PathPrefix(`/admin`)";
          };
        };

        # Vaultwarden service
        services.vaultwarden.loadBalancer.servers = [
          { url = "http://localhost:${toString config.services.vaultwarden.config.ROCKET_PORT}"; }
        ];
      };
    };
  };
}
