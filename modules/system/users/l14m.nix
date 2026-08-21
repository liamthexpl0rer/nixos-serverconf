{
  flake = {
    meta.users.l14m = {
      git = {
        email = "liamthexpl0rer@l14mx.de";
        username = "liamthexpl0rer";
        signingkey = "76337F2CA1CB537D";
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
          # Nitrokey
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINZhROIr/0JD+1Rv55d70X3Own+I6NZDSovqwOo+b3Q3 openpgp:0x3AAD4709"

          # Nitrokey (Backup)
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIArv7NBTlJQUYN1tXK85Cp+aAA/kBYeyDYSVTg4my8+V openpgp:0x08F58F22"
        ];
      };
    };
  };
}
