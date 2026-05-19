{
  flake.modules.nixos.base = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      bind
      tree
      unzip
      htop
      git
    ];
  };
}
