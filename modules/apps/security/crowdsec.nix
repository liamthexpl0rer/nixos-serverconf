{
  flake.modules.nixos.crowdsec = { inputs, config, ... }: {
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
      "crowdsec/console-enroll-key" = { owner = "crowdsec"; };
    };

    services.crowdsec = {
      enable = true;
      hub.collections = [ "crowdsecurity/linux" ];

      console.enrollKeyFile = config.sops.secrets."crowdsec/console-enroll-key".path;
    };

    # Firewall bouncer — auto-registers itself with the local LAPI
    services.crowdsec-firewall-bouncer = {
      enable = true;
      registerBouncer.enable = true;
    };
  };
}
