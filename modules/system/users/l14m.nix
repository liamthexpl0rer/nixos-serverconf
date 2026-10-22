{
  flake = {
    meta.users.l14m = {
      git = {
        email = "liamthexpl0rer@l14mx.de";
        username = "liamthexpl0rer";
        signingkey = "6DF02F41092A9B30";
      };
    };

    modules.nixos.l14m = { pkgs, ... }: {
      users.users.l14m = {
        isNormalUser = true;
        description = "L14m";
        extraGroups = [
          "networkmanager"
          "wheel"
          "podman"
        ];
        initialPassword = "initpw";

        openssh.authorizedKeys.keys = [
          # Main2
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIArv7NBTlJQUYN1tXK85Cp+aAA/kBYeyDYSVTg4my8+V openpgp:0x08F58F22"
        ];
      };
    };
  };
}
