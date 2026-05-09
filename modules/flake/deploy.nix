{ inputs, ... }: {

  flake = { lib, config, ... }: {
    deploy.nodes = lib.mapAttrs' (
      hostname: nixosConfiguration:
      let
        inherit (nixosConfiguration.config.nixpkgs.hostPlatform) system;
      in
      {
        name = hostname;
        value = {
          inherit hostname;
          fastConnection = false;
          profiles.system = {
            sshUser = "root";
            remoteBuild = true;
            confirmTimeout = 300;
            path = nixosConfiguration;
          };
        };
      }
    ) config.nixosConfigurations;
  };
}
