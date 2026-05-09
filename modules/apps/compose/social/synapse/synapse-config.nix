{
  flake.nixos.modules.synapse = { pkgs, config, lib, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # Synapse configuration
        "synapse/domain" = { };
        "synapse/server-name" = { };
        "synapse/database/password" = { };
        "synapse/secret-keys/signing" = { };
        "synapse/secret-keys/registration" = { };
        "synapse/secret-keys/macaroon" = { };
        "synapse/secret-keys/form" = { };

        # Mail configuration
        "mail/smtp/from" = { };
        "mail/smtp/host" = { };
        "mail/smtp/port" = { };
        "mail/smtp/username" = { };
        "mail/smtp/password" = { };

        # OIDC configuration
        "synapse/oidc/issuer" = { };
        "synapse/oidc/client_id" = { };
        "synapse/oidc/client_secret" = { };
      };
      templates = {
        "docker-synapse/homeserver.yaml".content = ''
          server_name: ${config.sops.placeholder."synapse/server-name"}
          public_baseurl: "https://${config.sops.placeholder."synapse/domain"}"
          pid_file: /homeserver.pid
          listeners:
            - port: 8008
              resources:
              - compress: false
                names:
                - client
                - federation
              tls: false
              type: http
              x_forwarded: true
          database:
            name: psycopg2
            args:
              host: postgres
              dbname: synapse
              user: synapse
              password: ${config.sops.placeholder."synapse/database/password"}
              cp_min: 5
              cp_max: 10

          log_config: "/data/log.config"
          media_store_path: /media_store
          registration_shared_secret: ${config.sops.placeholder."synapse/secret-keys/registration"}
          report_stats: false
          macaroon_secret_key: ${config.sops.placeholder."synapse/secret-keys/macaroon"}
          form_secret: ${config.sops.placeholder."synapse/secret-keys/form"}
          signing_key_path: "/data/signing.key"
          trusted_key_servers:
            - server_name: "matrix.org"

          max_event_delay_duration: 24h

          rc_message:
            per_second: 0.5
            burst_count: 30

          rc_delayed_event_mgmt:
            per_second: 1
            burst_count: 20

          retention:
            enabled: true
            default_policy:
              min_lifetime: 4w
              max_lifetime: 1y

          email:
            smtp_host: ${config.sops.placeholder."mail/smtp/host"}
            smtp_port: ${config.sops.placeholder."mail/smtp/port"}
            smtp_user: ${config.sops.placeholder."mail/smtp/username"}
            smtp_pass: ${config.sops.placeholder."mail/smtp/password"}
            force_tls: true
            require_transport_security: true
            enable_tls: true
            enable_notifs: true
            notif_from: "Your Friendly %(app)s homeserver <${config.sops.placeholder."mail/smtp/from"}>"
            notif_for_new_users: false
            client_base_url: "https://${config.sops.placeholder."synapse/domain"}"
            validation_token_lifetime: 15m
            invite_client_location: "https://app.element.io"

          oidc_providers:
            - idp_id: authentik
              idp_name: Authentik
              discover: true
              issuer: ${config.sops.placeholder."synapse/oidc/issuer"}
              client_id: ${config.sops.placeholder."synapse/oidc/client_id"}
              client_secret: ${config.sops.placeholder."synapse/oidc/client_secret"}
              scopes:
                - "openid"
                - "profile"
                - "email"
              user_mapping_provider:
                config:
                  localpart_template: "{{ user.preferred_username }}"
                  display_name_template: "{{ user.name|capitalize }}"
          jwt_config:
              enabled: true
              secret: ${config.sops.placeholder."synapse/oidc/client_secret"}
              algorithm: "RS256"

          experimental_features:
            msc3266_enabled: true
            msc4222_enabled: true
        '';
        "docker-synapse/log.config".content = ''
          version: 1

          formatters:
            precise:

              format: '%(asctime)s - %(name)s - %(lineno)d - %(levelname)s - %(request)s - %(message)s'


          handlers:


            console:
              class: logging.StreamHandler
              formatter: precise

          loggers:
              # This is just here so we can leave `loggers` in the config regardless of whether
              # we configure other loggers below (avoid empty yaml dict error).
              _placeholder:
                  level: "INFO"



              synapse.storage.SQL:
                  # beware: increasing this to DEBUG will make synapse log sensitive
                  # information such as access tokens.
                  level: INFO




          root:
              level: INFO


              handlers: [console]


          disable_existing_loggers: false
        '';
        "docker-synapse/signing.key".content = ''
          ${config.sops.placeholder."synapse/secret-keys/signing"}
        '';
       };
    };
  };
}