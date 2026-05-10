{ config, pkgs, ... }: {

  flake.modules.nixos."hosts/l14m-virtual-1" = { pkgs, ... }: {
    imports = [
      # Include the results of the hardware scan.
      ./_hardware-configuration.nix
    ] ++ (with config.flake.modules.nixos; [
        base

        # --- Users ---
        l14m

        # --- Services/Programs ---
        traefik
        crowdsec
        owncast
        watchtower
    ]);

    home-manager.users.l14m = {
      imports = with config.flake.modules.homeManager; [
        base
      ];
      home.stateVersion = "25.11";
    };

    # This value determines the NixOS release from which the default
    # settings for stateful data, like file locations and database versions
    # on your system were taken. It‘s perfectly fine and recommended to leave
    # this value at the release version of the first install of this system.
    # Before changing this value read the documentation for this option
    # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
    system.stateVersion = "25.11"; # Did you read the comment?
  };
}
