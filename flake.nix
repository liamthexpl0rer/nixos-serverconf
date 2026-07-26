{
  description = "NixOS configuration with flake-parts";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nur.url = "github:nix-community/NUR";
    systems.url = "github:nix-systems/default";

    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";

    import-tree.url = "github:vic/import-tree";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    # Should be removed in the future (replaced by keycloak)
    authentik-nix.url = "github:nix-community/authentik-nix";
    authentik-nix.inputs.flake-parts.follows = "flake-parts";

    # CrowdSec refactored module (nixpkgs PR #535319) — remove once merged
    nixpkgs-crowdsec.url = "github:TornaxO7/nixpkgs/saltsprint";
  };

  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; }
    (inputs.import-tree ./modules);
}
