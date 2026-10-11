{
  flake.modules.nixos.grafana =
    { config, pkgs, ... }:
    let
      user = "grafana";
    in
    {
      # SOPS secrets
      sops = {
        secrets = {
          # SMTP mail
          "mail/smtp/password" = {
            owner = user;
          };

          # Grafana
          "grafana/secret_key" = {
            owner = user;
          };
          "grafana/oidc/client_secret" = {
            owner = user;
          };
          "grafana/oidc/client_secret_digest" = { };
        };
      };

      # OIDC Configuration
      services.authelia.instances.main.enable = true;
      my.authelia.oidcClients = [
        {
          client_id = "grafana";
          client_name = "Grafana";
          client_secret = config.sops.placeholder."grafana/oidc/client_secret_digest";
          public = false;
          authorization_policy = "admin_only";
          require_pkce = true;
          pkce_challenge_method = "S256";
          redirect_uris = [ "https://${config.my.grafana.domain}/login/generic_oauth" ];
          scopes = [
            "openid"
            "profile"
            "email"
            "groups"
          ];
        }
      ];

      # Grafana
      services.grafana = {
        enable = true;

        settings = {
          analytics.reporting_enabled = false;
          security.secret_key = "$__file{${config.sops.secrets."grafana/secret_key".path}}";
          server = {
            root_url = "https://${config.my.grafana.domain}/";
            http_port = 3001;
          };

          database = {
            type = "postgres";
            host = "/var/run/postgresql";
            user = user;
          };

          smtp = {
            enabled = true;
            host = "${config.my.mail.smtp.host}:${toString config.my.mail.smtp.port}";
            user = config.my.mail.smtp.username;
            from_address = config.my.mail.smtp.username;
            password = "$__file{${config.sops.secrets."mail/smtp/password".path}}";
          };

          "auth.generic_oauth" = {
            enabled = true;
            name = "SSO";
            allow_sign_up = true;
            skip_org_role_sync = true;
            client_id = "grafana";
            client_secret = "$__file{${config.sops.secrets."grafana/oidc/client_secret".path}}";
            scopes = "openid email profile groups";
            auth_url = "https://${config.my.authelia.domain}/api/oidc/authorization";
            token_url = "https://${config.my.authelia.domain}/api/oidc/token";
            api_url = "https://${config.my.authelia.domain}/api/oidc/userinfo";
            use_pkce = true;
            login_attribute_path = "preferred_username";
            email_attribute_path = "email";
            name_attribute_path = "name";
          };
        };

        provision = {
          enable = true;
          datasources.settings.datasources = [
            {
              name = "Prometheus";
              type = "prometheus";
              url = "http://${config.services.prometheus.listenAddress}:${toString config.services.prometheus.port}";
              isDefault = true;
              editable = false;
            }
            {
              name = "Loki";
              type = "loki";
              url = "http://127.0.0.1:3100";
              isDefault = false;
              editable = false;
            }
          ];

          dashboards.settings.providers = [
            {
              name = "default";
              options.path = ./_dashboards;
              allowUiUpdates = true;
            }
          ];
        };
      };

      # Loki
      services.loki = {
        enable = true;
        configFile = ./_config/loki-config.yaml;
      };

      # Alloy
      services.alloy = {
        enable = true;
        configPath = ./_config/alloy.alloy;
      };

      # Prometheus
      services.prometheus = {
        enable = true;
        port = 9001;

        exporters.node = {
          enable = true;
          enabledCollectors = [ "systemd" ];
          port = 9002;
        };

        scrapeConfigs = [
          {
            job_name = "local";
            static_configs = [
              {
                targets = [ "127.0.0.1:${toString config.services.prometheus.exporters.node.port}" ];
                labels.instance = config.networking.hostName;
              }
            ];
          }
        ];
      };

      # Postgres Configuration
      services.postgresql = {
        enable = true;
        ensureUsers = [
          {
            name = user;
            ensureDBOwnership = true;
          }
        ];
        ensureDatabases = [ user ];
      };

      # Traefik Proxy
      services.traefik = {
        enable = true;
        dynamicConfigOptions.http = {
          # Grafana router
          routers.grafana = {
            service = "grafana";
            entrypoints = [ "websecure" ];
            rule = "Host(`${config.my.grafana.domain}`)";
          };

          # Grafana service
          services.grafana.loadbalancer.servers = [
            { url = "http://127.0.0.1:${toString config.services.grafana.settings.server.http_port}"; }
          ];
        };
      };
    };
}
