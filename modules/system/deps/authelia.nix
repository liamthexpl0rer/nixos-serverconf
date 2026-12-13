{
  flake.modules.nixos.deps =
    { config, lib, ... }:
    let
      autheliaUser = config.services.authelia.instances.main.user;
      secretOpts = {
        owner = autheliaUser;
        mode = "0400";
        restartUnits = [ "authelia-main.service" ];
      };
    in
    {
      # SOPS secrets
      sops = {
        secrets = {
          "authelia/jwt_secret" = secretOpts;
          "authelia/storage_encryption_key" = secretOpts;
          "authelia/session_secret" = secretOpts;
          "authelia/oidc_hmac_secret" = secretOpts;
          "authelia/oidc_jwks_key" = secretOpts;

          "authelia/smtp/password" = {
            key = "mail/smtp/password";
            owner = autheliaUser;
          };
        };
        templates."authelia-oidc-clients.yaml" = {
          owner = autheliaUser;
          restartUnits = [ "authelia-main.service" ];
          content = builtins.toJSON { identity_providers.oidc.clients = config.my.authelia.oidcClients; };
        };
      };

      # Authelia Configuration
      services.authelia.instances.main = {
        settingsFiles = [ config.sops.templates."authelia-oidc-clients.yaml".path ];

        # Secrets
        secrets = {
          jwtSecretFile = config.sops.secrets."authelia/jwt_secret".path;
          storageEncryptionKeyFile = config.sops.secrets."authelia/storage_encryption_key".path;
          sessionSecretFile = config.sops.secrets."authelia/session_secret".path;
          oidcHmacSecretFile = config.sops.secrets."authelia/oidc_hmac_secret".path;
          oidcIssuerPrivateKeyFile = config.sops.secrets."authelia/oidc_jwks_key".path;
        };
        environmentVariables = {
          AUTHELIA_NOTIFIER_SMTP_PASSWORD_FILE = config.sops.secrets."authelia/smtp/password".path;
        };

        settings = {
          theme = "auto";
          log.level = "info";
          default_2fa_method = "totp";
          server.address = "tcp://localhost:9091/";

          regulation = {
            max_retries = 3;
            find_time = "2m";
            ban_time = "5m";
          };

          session = {
            cookies = [
              {
                domain = config.my.domain;
                authelia_url = "https://${config.my.authelia.domain}";
              }
            ]
            ++ lib.optionals (config.my.domain2 != null) [
              {
                domain = config.my.domain2;
                authelia_url = "https://${config.my.authelia.domain2}";
              }
            ];
            redis = {
              host = config.services.redis.servers.authelia.unixSocket;
              port = 0;
              database_index = 0;
            };
          };

          identity_validation.reset_password.jwt_lifespan = "15 minutes";

          # First factor
          authentication_backend = {
            refresh_interval = "5m";
            password_reset.disable = false;
            password_change.disable = false;

            file = {
              path = "/var/lib/authelia-main/users_database.yml";
              watch = true;
              password.algorithm = "argon2";
            };
          };

          # Second factor
          totp.issuer = config.my.authelia.domain;
          webauthn = {
            disable = false;
            display_name = "Authelia";
            enable_passkey_login = true;
            experimental_enable_passkey_uv_two_factors = true; # Unsupported. Satisfy two_factor policy
            attestation_conveyance_preference = "indirect";
            timeout = "60s";
            filtering.prohibit_backup_eligibility = true; # Deny synchronized passkeys
          };

          # Authorization
          access_control = {
            default_policy = "deny";

            networks = [
              {
                name = "localhost";
                networks = [
                  "127.0.0.1/32"
                  "::1/128"
                ];
              }
              {
                name = "internal";
                networks = [
                  "10.0.0.0/8"
                  "172.16.0.0/12"
                  "192.168.0.0/16"
                ];
              }
            ];
            rules = [
              {
                domain = [ "*.${config.my.domain}" ];
                policy = "two_factor";
                subject = [ "group:admins" ];
              }
            ]
            ++ lib.optionals (config.my.domain2 != null) [
              {
                domain = [ "*.${config.my.domain2}" ];
                policy = "two_factor";
                subject = [ "group:admins" ];
              }
            ];
          };

          # Storage
          storage.postgres = {
            address = "/var/run/postgresql";
            database = "authelia-main";
            username = autheliaUser;
          };

          notifier = {
            disable_startup_check = true;
            smtp = {
              address = "submissions://${config.my.mail.smtp.host}:${toString config.my.mail.smtp.port}";
              sender = "Authelia <${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}>";
              username = config.my.mail.smtp.username;
            };
          };

          identity_providers.oidc.authorization_policies = {
            admin_only = {
              default_policy = "deny";
              rules = [
                {
                  policy = "two_factor";
                  subject = [ "group:admins" ];
                }
              ];
            };
          };
        };
      };

      # Redis session store
      services.redis.servers.authelia = {
        enable = true;
        port = 0;
        unixSocket = "/run/redis-authelia/redis.sock";
        unixSocketPerm = 660;
      };
      users.users.${autheliaUser}.extraGroups = [ "redis-authelia" ];

      # Postgres Configuration
      services.postgresql = {
        enable = true;
        ensureUsers = [
          {
            name = autheliaUser;
            ensureDBOwnership = true;
          }
        ];
        ensureDatabases = [ autheliaUser ];
      };

      # Traefik Proxy
      services.traefik.dynamicConfigOptions = {
        http = {
          # Authelia router
          routers = {
            authelia = {
              service = "authelia";
              entryPoints = [ "websecure" ];
              rule = "Host(`${config.my.authelia.domain}`)";
            };
          }
          // lib.optionalAttrs (config.my.authelia.domain2 != null) {
            authelia2 = {
              service = "authelia";
              entryPoints = [ "websecure" ];
              rule = "Host(`${config.my.authelia.domain2}`)";
            };
          };

          # Authelia service
          services.authelia.loadbalancer.servers = [ { url = "http://localhost:9091"; } ];

          # Authelia middleware
          middlewares.authelia.forwardAuth = {
            address = "http://localhost:9091/api/authz/forward-auth";
            trustForwardHeader = true;
            maxResponseBodySize = 8192;
            authResponseHeaders = [
              "Remote-User"
              "Remote-Groups"
              "Remote-Name"
              "Remote-Email"
            ];
          };
        };
      };
    };
}
