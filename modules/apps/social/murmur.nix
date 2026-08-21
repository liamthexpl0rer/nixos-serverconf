{
  flake.modules.nixos.murmur = {
    services.murmur = {
      enable = true;
      openFirewall = true;
    };
  };
}
