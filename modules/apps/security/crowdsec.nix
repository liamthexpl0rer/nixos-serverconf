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
      disabledModules = [
        "services/security/crowdsec.nix"
        "services/security/crowdsec-firewall-bouncer.nix"
      ];
      imports = [
        "${inputs.nixpkgs-crowdsec}/nixos/modules/services/security/crowdsec/default.nix"
        "${inputs.nixpkgs-crowdsec}/nixos/modules/services/security/crowdsec-firewall-bouncer.nix"
      ];

      # SOPS secrets
      sops.secrets = {
        "crowdsec/console-enroll-key" = { };
      };

      # Crowdsec configuration
      services.crowdsec = {
        enable = true;
        package = inputs.nixpkgs-crowdsec.legacyPackages.${pkgs.stdenv.hostPlatform.system}.crowdsec;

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
        };
      };

      # Firewall bouncer — auto-registers itself with the local LAPI
      services.crowdsec-firewall-bouncer = {
        enable = true;
        registerBouncer.enable = true;
      };
    };
}
