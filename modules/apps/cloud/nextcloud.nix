{
  flake.modules.nixos.nextcloud = { config, pkgs, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # SMTP mail
        "mail/smtp/password" = { };

        # Nextcloud secrets
        "nextcloud/adminpass" = { owner = "nextcloud"; };
        "nextcloud/oidc/client_secret" = { };
        "nextcloud/oidc/client_secret_digest" = { };
      };
      templates."nextcloud-oidc-client.yaml" = {
        owner = config.services.authelia.instances.main.user;
        content = ''
          identity_providers:
            oidc:
              authorization_policies:
                nak_only:
                  default_policy: 'deny'
                  rules:
                    - policy: 'two_factor'
                      subject: ['group:admins']
                    - policy: 'one_factor'
                      subject: ['group:nak']
              clients:
                - client_id: 'nextcloud'
                  client_name: 'Nextcloud'
                  client_secret: '${config.sops.placeholder."nextcloud/oidc/client_secret_digest"}'
                  public: false
                  authorization_policy: 'nak_only'
                  require_pkce: true
                  pkce_challenge_method: 'S256'
                  backchannel_logout_uri: 'https://${config.my.nextcloud.domain}/apps/user_oidc/backchannel-logout/Authelia'
                  backchannel_logout_session_required: true
                  redirect_uris:
                    - 'https://${config.my.nextcloud.domain}/apps/user_oidc/code'
                  scopes: ['openid', 'profile', 'email', 'groups']
        '';
      };
    };

    # OIDC configuration
    services.authelia.instances.main = {
      enable = true;
      settingsFiles = [ config.sops.templates."nextcloud-oidc-client.yaml".path ];
    };
    systemd.services.nextcloud-oidc = {
      after = [ "nextcloud-setup.service" ];
      wantedBy = [ "multi-user.target" ];
      path = [ config.services.nextcloud.occ ];
      serviceConfig = {
        Type = "oneshot";
        User = "nextcloud";
        LoadCredential = [
          "oidc_secret:${config.sops.secrets."nextcloud/oidc/client_secret".path}"
          "mail_smtppassword:${config.sops.secrets."mail/smtp/password".path}"
        ];
      };
      script = ''
        SECRET=$(cat "$CREDENTIALS_DIRECTORY/oidc_secret")
        nextcloud-occ user_oidc:provider Authelia \
          --clientid="nextcloud" \
          --clientsecret="$SECRET" \
          --discoveryuri="https://${config.my.authelia.domain}/.well-known/openid-configuration" \
          --scope="openid email profile groups" \
          --unique-uid=0
      '';
    };

    # Configuration
    services.nextcloud = {
      enable = true;
      database.createLocally = true;
      package = pkgs.nextcloud33;
      hostName = config.my.nextcloud.domain;

      # Auto updates
      autoUpdateApps = {
        enable = true;
        startAt = "05:00:00";
      };

      # Nextcloud Apps
      appstoreEnable = true;
      extraApps = with config.services.nextcloud.package.packages.apps; { inherit user_oidc contacts groupfolders; };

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
        mail_smtpname = config.my.mail.smtp.username;
        mail_smtphost = config.my.mail.smtp.host;
        mail_smtpport = config.my.mail.smtp.port;
        mail_from_address = config.my.mail.smtp.from_address;
        mail_domain = config.my.mail.smtp.from_domain;
      };

      secrets.mail_smtppassword = "${config.sops.secrets."mail/smtp/password".path}";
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
          };
        };

        services.nextcloud.loadbalancer.servers = [{ url = "http://127.0.0.1:8889"; }];
      };
    };
  };
}