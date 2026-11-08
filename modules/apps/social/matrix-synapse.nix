{
  flake.modules.nixos.synapse = { config, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # SMTP mail
        "mail/smtp/password" = { };

        # Synapse OIDC
        "synapse/oidc/client_secret" = { };
        "synapse/oidc/client_secret_digest" = { };

        # Synapse secrets
        "synapse/secret/livekit_api_key" = { };
        "synapse/secret/registration_shared_secret" = { };
        "synapse/secret/macaroon_secret_key" = { };
        "synapse/secret/form_secret" = { };
      };
      templates = {
        "synapse-secrets.yaml" = {
          owner = "matrix-synapse";
          content = ''
            registration_shared_secret: ${config.sops.placeholder."synapse/secret/registration_shared_secret"}
            macaroon_secret_key: ${config.sops.placeholder."synapse/secret/macaroon_secret_key"}
            form_secret: ${config.sops.placeholder."synapse/secret/form_secret"}

            email:
              smtp_pass: ${config.sops.placeholder."mail/smtp/password"}
              notif_from: "Your Friendly %(app)s homeserver <${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}>"

            oidc_providers:
              - idp_id: authelia
                idp_name: Authelia
                discover: true
                pkce_method: "always"
                issuer: https://${config.my.authelia.domain}
                client_id: matrix-synapse
                client_secret: ${config.sops.placeholder."synapse/oidc/client_secret"}
                scopes:
                  - openid
                  - profile
                  - email
                user_mapping_provider:
                  config:
                    localpart_template: "{{ user.preferred_username }}"
                    display_name_template: "{{ user.name|capitalize }}"
          '';
        };
        "synapse-livekit-secret.txt".content = ''
          matrix: ${config.sops.placeholder."synapse/secret/livekit_api_key"}
        '';
      };
    };

    # OIDC Configuration
    services.authelia.instances.main.enable = true;
    my.authelia.oidcClients = [
      {
        client_id = "matrix-synapse";
        client_name = "Matrix";
        client_secret = config.sops.placeholder."synapse/oidc/client_secret_digest";
        public = false;
        authorization_policy = "admin_only";
        require_pkce = true;
        pkce_challenge_method = "S256";
        redirect_uris = [ "https://${config.my.synapse.domain}/_synapse/client/oidc/callback" ];
        scopes = [
          "openid"
          "profile"
          "email"
        ];
      }
    ];

    # Configuration
    services.matrix-synapse = {
      enable = true;
      extras = [ "oidc" ];
      extraConfigFiles = [ config.sops.templates."synapse-secrets.yaml".path ];

      # Configuration
      settings = {
        server_name = config.my.synapse.server_name;
        public_baseurl = "https://${config.my.synapse.domain}";
        listeners = [
          {
            port = 8008;
            resources = [
              {
                compress = false;
                names = [
                  "client"
                  "federation"
                ];
              }
            ];
            tls = false;
            type = "http";
            x_forwarded = true;
          }
        ];

        # Database
        database = {
          name = "psycopg2";
          args = {
            host = "/var/run/postgresql";
            database = "matrix-synapse";
            cp_min = 5;
            cp_max = 10;
          };
        };
        log_config = "${config.services.matrix-synapse.dataDir}/homeserver.log.config";
        media_store_path = "${config.services.matrix-synapse.dataDir}/media_store";
        report_stats = false;
        signing_key_path = "${config.services.matrix-synapse.dataDir}/homeserver.signing.key";
        trusted_key_servers = [ { server_name = "matrix.org"; } ];
        max_event_delay_duration = "24h";
        rc_message = {
          per_second = 0.5;
          burst_count = 30;
        };
        rc_delayed_event_mgmt = {
          per_second = 1;
          burst_count = 20;
        };

        # Room publication
        room_list_publication_rules = [
          {
            user_id = "@liamthexpl0rer:${config.my.synapse.server_name}";
            alias = "*";
            room_id = "*";
            action = "allow";
          }
        ];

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
          smtp_user = config.my.mail.smtp.username;
          smtp_host = config.my.mail.smtp.host;
          smtp_port = config.my.mail.smtp.port;
          require_transport_security = true;
          enable_tls = true;
          enable_notifs = true;
          notif_for_new_users = false;
          client_base_url = "https://${config.my.synapse.domain}";
          validation_token_lifetime = "15m";
          invite_client_location = "https://app.cinny.in";
        };

        # Experimental features
        experimental_features = {
          msc3266_enabled = true;
          msc4222_enabled = true;
        };
      };
    };

    # MatrixRTC
    services.livekit = {
      enable = true;
      openFirewall = true;
      keyFile = config.sops.templates."synapse-livekit-secret.txt".path;
      settings = {
        room.auto_create = false;
        rtc.use_external_ip = true;
      };
    };
    services.lk-jwt-service = {
      enable = true;
      port = 8666;
      keyFile = config.sops.templates."synapse-livekit-secret.txt".path;
      livekitUrl = "wss://${config.my.synapse.domain}/livekit/sfu";
    };

    # NGINX Configuration
    services.nginx = {
      enable = true;
      virtualHosts."${config.my.synapse.server_name}" = {
        listen = [
          {
            addr = "127.0.0.1";
            port = 8888;
          }
        ];
        locations = {
          "/.well-known/matrix/server".extraConfig = ''
            access_log off;
            add_header Access-Control-Allow-Origin *;
            default_type application/json;
            return 200 '{"m.server": "${config.my.synapse.domain}:443"}';
          '';
          "/.well-known/matrix/client".extraConfig = ''
            access_log off;
            add_header Access-Control-Allow-Origin *;
            default_type application/json;
            return 200 '{
              "m.homeserver": {
                  "base_url": "https://${config.my.synapse.domain}"
              },
              "org.matrix.msc4143.rtc_foci": [
               {
                 "type": "livekit", "livekit_service_url": "https://${config.my.synapse.domain}/livekit/jwt"
               }
              ]
            }';
          '';
          "/.well-known/matrix/support".extraConfig = ''
            access_log off;
            add_header Access-Control-Allow-Origin *;
            default_type application/json;
            return 200 '{
              "contacts": [
                {
                  "email_address": "${config.my.mail.contact}",
                  "matrix_id": "@liamthexpl0rer:${config.my.synapse.server_name}",
                  "role": "m.role.admin"
                }
              ]
            }';
          '';
        };
      };
    };

    # Postgres Configuration
    services.postgresql = {
      enable = true;
      ensureUsers = [
        {
          name = "matrix-synapse";
          ensureDBOwnership = true;
        }
      ];
      ensureDatabases = [ "matrix-synapse" ];
    };

    # Crowdsec whitelist
    services.crowdsec.settings.postOverflows.s01Whitelist = [
      {
        name = "matrix-whitelist";
        description = "Whitelist known false positives from Matrix/Synapse clients and federation";
        whitelist = {
          reason = "Matrix/Synapse known false positives";
          expression = [''
            evt.Overflow.Alert.GetScenario() == 'crowdsecurity/http-probing' && all(evt.Overflow.Alert.Events, {
              .GetMeta('http_verb') == 'GET' && .GetMeta('http_status') == '404' && (
                .GetMeta('http_path') matches '^/_matrix/client/(r0|v3)/rooms/[^/]+/state/m\\.room\\.encryption/?$' ||
                .GetMeta('http_path') matches '^/_matrix/federation/v1/event/[^/]+$'
              ) ||
              .GetMeta('http_verb') == 'GET' && .GetMeta('http_status') == '403' && (
                .GetMeta('http_path') matches '^/_matrix/client/(r0|v3)/sync[?$]' ||
                .GetMeta('http_path') matches '^/_matrix/client/versions' ||
                .GetMeta('http_path') matches '^/_matrix/client/(r0|v1|v3)/rooms/[^/]+/(context/[^/]+|hierarchy|messages)/?$' ||
                .GetMeta('http_path') matches '^/_matrix/client/(r0|v3)/user/[^/]+/account_data/[^/]' ||
                .GetMeta('http_path') matches '^/_matrix/client/v1/media/thumbnail/[^/]+/[^/]+?$'
              )
            }) ||

            evt.Overflow.Alert.GetScenario() == 'crowdsecurity/http-crawl-non_statics' && all(evt.Overflow.Alert.Events, {
              .GetMeta('http_verb') == 'GET' && .GetMeta('http_status') == '200' && (
                .GetMeta('http_path') matches '^/_matrix/client/v1/media/thumbnail/[^/]+/[^/]+?$'
              ) 
            })
          ''];
        };
      }
      {
        name = "synapse-whitelist";
        description = "Whitelist known false-positives from the synapse admin API";
        whitelist = {
          reason = "Synapse admin API false-positives";
          expression = [''
            evt.Overflow.Alert.GetScenario() == 'crowdsecurity/http-crawl-non_statics' && all(evt.Overflow.Alert.Events, {
              .GetMeta('http_verb') == 'GET' && .GetMeta('http_status') == '200' && (
                .GetMeta('http_path') matches '^/_synapse/admin/(v1|v2)/(users|rooms)/[^/]+' ||
                .GetMeta('http_path') matches '^/_synapse/admin/v1/statistics/users/([^/]|[^/]+?$)'
              )
            }) ||

            evt.Overflow.Alert.GetScenario() == 'crowdsecurity/http-probing' && all(evt.Overflow.Alert.Events, {
              .GetMeta('http_verb') == 'GET' && .GetMeta('http_status') == '403' && (
                .GetMeta('http_path') matches '^/_synapse/admin/v2/users/[^/]' ||
                .GetMeta('http_path') matches '^/_synapse/admin/v1/statistics/users/[^/]+?$'
              ) 
            }) ||

            evt.Overflow.Alert.GetScenario() == 'crowdsecurity/http-admin-interface-probing' && all(evt.Overflow.Alert.Events, {
              .GetMeta('http_verb') == 'OPTIONS' && .GetMeta('http_status') == '403' && (
                .GetMeta('http_path') matches '^/_synapse/admin/(v1|v2)/(users|rooms)/[^/]' ||
                .GetMeta('http_path') matches '^/_synapse/admin/v1/statistics/users/[^/]+?$'
              ) ||
              .GetMeta('http_verb') == 'GET' && .GetMeta('http_status') == '404' && (
                .GetMeta('http_path') matches '^/_synapse/admin/v1/rooms/[^/]+'
              )
            })
          ''];
        };
      }
    ];

    # Traefik Proxy
    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        middlewares = {
          strip-livekit-jwt.stripPrefix.prefixes = [ "/livekit/jwt" ];
          strip-livekit-sfu.stripPrefix.prefixes = [ "/livekit/sfu" ];
        };

        routers = {
          # Synapse routers
          synapse-nginx = {
            service = "synapse-nginx";
            entrypoints = "websecure";
            rule = "Host(`${config.my.synapse.server_name}`)";
          };
          synapse-server = {
            service = "synapse-server";
            entrypoints = "websecure";
            rule = "Host(`${config.my.synapse.domain}`)";
          };

          # MatrixRTC/Livekit routers
          synapse-livekit-jwt = {
            service = "synapse-livekit-jwt";
            entrypoints = "websecure";
            rule = "Host(`${config.my.synapse.domain}`) && PathPrefix(`/livekit/jwt`)";
            middlewares = [ "strip-livekit-jwt" ];
          };
          synapse-livekit-sfu = {
            service = "synapse-livekit-sfu";
            entrypoints = "websecure";
            rule = "Host(`${config.my.synapse.domain}`) && PathPrefix(`/livekit/sfu`)";
            middlewares = [ "strip-livekit-sfu" ];
          };
        };
        services = {
          #Synapse services
          synapse-nginx.loadbalancer.servers = [ { url = "http://localhost:8888"; } ];
          synapse-server.loadbalancer.servers = [ { url = "http://localhost:8008"; } ];

          # MatrixRTC/Livekit services
          synapse-livekit-jwt.loadbalancer.servers = [
            { url = "http://localhost:${toString config.services.lk-jwt-service.port}"; }
          ];
          synapse-livekit-sfu.loadbalancer.servers = [
            { url = "http://localhost:${toString config.services.livekit.settings.port}"; }
          ];
        };
      };
    };
  };
}
