{
  flake.modules.nixos.crowdsec =
    {
      lib,
      inputs,
      config,
      pkgs,
      ...
    }:
    {
      # SOPS secrets
      sops.secrets = {
        "crowdsec/console-enroll-key" = { };
      };

      # Crowdsec configuration
      services.crowdsec = {
        enable = true;

        hub.collections = [
          "crowdsecurity/linux"
        ]
        ++ lib.optionals config.services.traefik.enable [
          "crowdsecurity/traefik"
          "crowdsecurity/http-cve"
        ];
        readOnlyPaths = lib.mkIf config.services.traefik.enable [ config.services.traefik.dataDir ];

        settings = {
          console.enrollKeyFile = config.sops.secrets."crowdsec/console-enroll-key".path;
          config = {
            api.server = {
              listen_uri = "127.0.0.1:8089"; # Only change the port otherwise traefik will break!
              online_client.credentials_path = "${config.services.crowdsec.settings.config.config_paths.data_dir}/online_api_credentials.yaml";
            };

            prometheus = {
              enabled = true;
              level = "full";
              listen_addr = "127.0.0.1";
              listen_port = 8090;
            };
          };
          acquisitions = lib.mkIf config.services.traefik.enable [
            {
              filenames = [ config.services.traefik.staticConfigOptions.accessLog.filePath ];
              labels.type = "traefik";
            }
          ];

          # Disable scenarios
          postOverflows.s01Whitelist = [
            {
              name = "disable-http-generic-403-bf";
              whitelist = {
                reason = "Bouncer feedback-loop amplifier";
                expression = [
                  ''
                    evt.Overflow.Alert.GetScenario() == 'LePresidente/http-generic-403-bf'
                  ''
                ];
              };
            }
          ];
        };
      };

      # Firewall bouncer — auto-registers itself with the local LAPI
      services.crowdsec-firewall-bouncer = {
        enable = true;
        registerBouncer.enable = true;
      };
    };
}
