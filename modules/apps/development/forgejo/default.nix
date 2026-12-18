{
  flake.modules.nixos.forgejo =
    { config, lib, ... }:
    let
      cfg = config.services.forgejo;
      srv = cfg.settings.server;
      inherit (lib.lists) head;
    in
    {
      # SOPS secrets
      sops.secrets = {
        "mail/smtp/password" = { };

        "forgejo/oidc/client_secret" = {
          owner = cfg.user;
        };
        "forgejo/oidc/client_secret_digest" = { };

        "forgejo/runner/secret" = {
          owner = cfg.user;
        };
      };

      # OIDC Configuration
      services.authelia.instances.main.enable = true;
      my.authelia.oidcClients = [
        {
          client_id = cfg.user;
          client_name = "Forgejo";
          client_secret = config.sops.placeholder."forgejo/oidc/client_secret_digest";
          public = false;
          authorization_policy = "admin_only";
          require_pkce = true;
          pkce_challenge_method = "S256";
          redirect_uris = [ "https://${config.my.forgejo.domain}/user/oauth2/callback" ];
          scopes = [
            "openid"
            "profile"
            "email"
          ];
        }
      ];
      systemd.services.forgejo.preStart =
        let
          adminCmd = "${lib.getExe cfg.package}";
          runner-secret = config.sops.secrets."forgejo/runner/secret".path;
        in
        ''
          # OAuth2 configuration
          ${adminCmd} admin auth add-oauth --name "Authelia" --provider "OpenID Connect" \
            --key "${cfg.user}" \
            --secret "$(cat ${config.sops.secrets."forgejo/oidc/client_secret".path})" \
            --auto-discover-url "https://${config.my.authelia.domain}/.well-known/openid-configuration" \
            --icon-url "https://${config.my.authelia.domain}/favicon.ico" \
            --skip-local-2fa

          # Runner registration
          ${adminCmd} forgejo-cli actions register --name "local" \
            --secret-file "${runner-secret}"
        '';

      services.forgejo = {
        enable = true;
        database = {
          type = "postgres";
          socket = "/var/run/postgresql";
        };
        lfs.enable = true;
        settings = {
          server = {
            DOMAIN = config.my.forgejo.domain;
            ROOT_URL = "https://${config.my.forgejo.domain}/";
            HTTP_ADDR = "localhost";
            HTTP_PORT = 3000;
            SSH_PORT = head config.services.openssh.ports;
          };
          oauth2_client = {
            REGISTER_EMAIL_CONFIRM = "disable";
            ENABLE_AUTO_REGISTRATION = true;
          };
          mailer = {
            ENABLED = true;
            SMTP_ADDR = config.my.mail.smtp.host;
            SMTP_PORT = config.my.mail.smtp.port;
            FROM = "${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}";
            USER = config.my.mail.smtp.username;
          };

          service.DISABLE_REGISTRATION = true;
        };
        secrets.mailer.PASSWD = config.sops.secrets."mail/smtp/password".path;
      };

      # Traefik Proxy
      services.traefik = {
        enable = true;
        dynamicConfigOptions.http = {
          routers.forgejo = {
            service = "forgejo";
            entrypoints = [ "websecure" ];
            rule = "Host(`${config.my.forgejo.domain}`)";
          };

          services.forgejo.loadbalancer.servers = [
            { url = "http://localhost:${toString srv.HTTP_PORT}"; }
          ];
        };
      };
    };
}
