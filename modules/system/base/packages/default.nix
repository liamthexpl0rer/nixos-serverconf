{
  flake.modules.nixos.base = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      bind
      tree
      unzip
      htop
    ];
  };
  flake.modules.homeManager.base = { pkgs, ... }: {
    home.packages = with pkgs; [
      vlc
      proton-vpn
    ];
  };
}
