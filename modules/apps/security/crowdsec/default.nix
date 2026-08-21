{
  flake.modules.nixos.crowdsec =
    {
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
        "${inputs.nixpkgs-crowdsec}/nixos/modules/services/security/crowdsec.nix"
        "${inputs.nixpkgs-crowdsec}/nixos/modules/services/security/crowdsec-firewall-bouncer.nix"
      ];

      # SOPS secrets
      sops.secrets = {
        "crowdsec/console-enroll-key" = { };
      };

      services.crowdsec = {
        enable = true;
        package = inputs.nixpkgs-crowdsec.legacyPackages.${pkgs.stdenv.hostPlatform.system}.crowdsec;

        hub.collections = [
          "crowdsecurity/linux"
          "crowdsecurity/traefik"
        ];
        readOnlyPaths = [ "/var/log/traefik" ];

        settings = {
          console.enrollKeyFile = config.sops.secrets."crowdsec/console-enroll-key".path;
          config.api.server.online_client.credentials_path =
            "${config.services.crowdsec.settings.config.config_paths.data_dir}/online_api_credentials.yaml";
          acquisitions = [
            {
              filenames = [ "/var/log/traefik/access.log" ];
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
