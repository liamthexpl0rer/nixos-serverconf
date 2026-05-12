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
    };
  };
}