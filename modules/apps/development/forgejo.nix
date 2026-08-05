{
  flake.modules.nixos.forgejo = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      # SMTP mail
      "mail/smtp/password" = { };
    };

    services.forgejo = {
      enable = true;
      lfs.enable = true;
      database.type = "postgres";

      settings = {
        server = {
          DOMAIN = config.my.forgejo.domain;
          ROOT_URL = "https://${config.my.forgejo.domain}/";
          HTTP_PORT = 3080;
        };
        service = {
          DISABLE_REGISTRATION = true;
          ENABLE_NOTIFY_MAIL = true;
        };
        mailer = {
          ENABLED = true;
          SMTP_ADDR = config.my.mail.smtp.host;
          SMTP_PORT = config.my.mail.smtp.port;
          FROM = "${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}";
          USER = config.my.mail.smtp.username;
        };
        # federation.ENABLED = true;
      };

      secrets = {
        mailer.PASSWD = config.sops.secrets."mail/smtp/password".path;
      };
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        routers.forgejo = {
          service = "forgejo";
          entrypoints = "websecure";
          rule = "Host(`${config.my.forgejo.domain}`)";
          tls.certresolver = "letsencrypt";
        };
        services.forgejo.loadbalancer.servers = [{ url = "http://localhost:${toString config.services.forgejo.settings.server.HTTP_PORT}"; }];
      };
    };
  };
}