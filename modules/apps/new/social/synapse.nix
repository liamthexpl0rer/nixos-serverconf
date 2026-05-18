{
  flake.modules.nixos.synapse = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      # SMTP mail
      "mail/smtp/from" = { };
      "mail/smtp/host" = { };
      "mail/smtp/port" = { };
      "mail/smtp/username" = { };
      "mail/smtp/password" = { };

      # Synapse default
      "synapse/domain" = { };
      "synapse/server_name" = { };
      "synapse/postgresql/password" = { };

      # Synapse OIDC
      "synapse/oidc/issuer" = { };
      "synapse/oidc/client_id" = { };
      "synapse/oidc/client_secret" = { };

      # Synapse secrets
      "synapse/secret/registration_shared_secret" = { };
      "synapse/secret/macaroon_secret_key" = { };
      "synapse/secret/form_secret" = { };
    };

    services.matrix-synapse = {
      enable = true;
      dataDir = "/opt/apps/matrix-synapse";

      # Configuration
      settings = {
        server_name = "${config.sops.secrets."synapse/server_name"}";
        public_baseurl = "https://${config.sops.secrets."synapse/domain"}";
        pid_file = "/opt/apps/matrix-synapse/homeserver.pid";
        listeners = [{
          port = 8008;
          resources = [{
            compress = false;
            names = [ "client" "federation" ];
          }];
          tls = false;
          type = "http";
          x_forwarded = true;
        }];

        # Database
        database = {
          name = "psycopg2";
          args = {
            host = "127.0.0.1";
            dbname = "synapse";
            user = "synapse";
            password = "${config.sops.secrets."synapse/postgresql/password"}";
            cp_min = 5;
            cp_max = 10;
          };
        };

        log_config = "/opt/apps/matrix-synapse/homeserver.log.config";
        media_store_path = "/opt/apps/matrix-synapse/media_store";
        registration_shared_secret = "${config.sops.secrets."synapse/secret/registration_shared_secret"}";
        report_stats = false;
        macaroon_secret_key = "${config.sops.secrets."synapse/secret/macaroon_secret_key"}";
        form_secret = "${config.sops.secrets."synapse/secret/form_secret"}";
        signing_key_path = "/opt/apps/matrix-synapse/homeserver.signing.key";
        trusted_key_servers = [{ server_name = "matrix.org"; }];
        max_event_delay_duration = "24h";
        rc_message = {
          per_second = 0.5;
          burst_count = 30;
        };
        rc_delayed_event_mgmt = {
          per_second = 1;
          burst_count = 20;
        };

        # Retention
        retention = {
          enabled = true;
          default_policy = {
            min_lifetime = "4w";
            max_lifetime = "1y";
          };
        };

        # E-Mail
        email = {
          smtp_host = "${config.sops.secrets."mail/smtp/host"}";
          smtp_port = config.sops.secrets."mail/smtp/port";
          smtp_user = "${config.sops.secrets."mail/smtp/username"}";
          smtp_pass = "${config.sops.secrets."mail/smtp/password"}";
          require_transport_security = true;
          enable_tls = true;
          enable_notifs = true;
          notif_from = "Your Friendly %(app)s homeserver <${config.sops.secrets."mail/smtp/from"}>";
          notif_for_new_users = false;
          client_base_url = "https://${config.sops.secrets."synapse/domain"}";
          validation_token_lifetime = "15m";
          invite_client_location = "https://app.cinny.in";
        };

        # OIDC
        oidc_providers = [{
          idp_id = "authentik";
          idp_name = "Authentik";
          discover = true;
          issuer = "${config.sops.secrets."synapse/oidc/issuer"}";
          client_id = "${config.sops.secrets."synapse/oidc/client_id"}";
          client_secret = "${config.sops.secrets."synapse/oidc/client_secret"}";
          scopes = [ "openid" "profile" "email" ];
          user_mapping_provider = {
            config = {
              localpart_template = "{{ user.preferred_username }}";
              display_name_template = "{{ user.name|capitalize }}";
            };
          };
        }];

        # Experimental features
        experimental_features = {
          msc3266_enabled = true;
          msc4222_enabled = true;
        };
      };
    };

    # NGINX Configuration
    services.nginx = {
      enable = true;

      virtualHosts."localhost" = {
        listen = [{ addr = "127.0.0.1"; port = 8888; }];

        locations = {
          "/.well-known/matrix/server" = {
            extraConfig = ''
              access_log off;
              add_header Access-Control-Allow-Origin *;
              default_type application/json;
              return 200 '{"m.server": "${config.sops.secrets."synapse/domain"}:443"}';
            '';
          };
          "/.well-known/matrix/client" = {
            extraConfig = ''
              access_log off;
              add_header Access-Control-Allow-Origin *;
              default_type application/json;
              return 200 '{
                 "m.homeserver": {
                      "base_url": "https://${config.sops.secrets."synapse/domain"}"
                 }
              }';
            '';
          };
        };
      };
    };

    # Postgres Configuration
    services.postgresql = {
      enable = true;

      ensureUsers = [{ name = "synapse"; ensureDBOwnership = true; }];
      ensureDatabases = [ "synapse" ];
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        routers = {
          synapse-server = {
            service = "synapse-server";
            entrypoints = "websecure";
            rule = "Host(`${config.sops.secrets."synapse/domain"}`)";
            tls.certresolver = "letsencrypt";
          };
          synapse-nginx = {
            service = "synapse-server";
              entrypoints = "websecure";
              rule = "Host(`${config.sops.secrets."synapse/server_name"}`)";
              tls.certresolver = "letsencrypt";
          };
        };

        services.synapse-server.loadbalancer.servers.url = "http://127.0.0.1:8008";
        services.synapse-nginx.loadbalancer.servers.url = "http://127.0.0.1:8888";
      };
    };
  };
}