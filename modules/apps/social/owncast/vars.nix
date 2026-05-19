{
  flake.modules.nixos.owncast = { lib, config, ... }: {
    options.my = {
      # Owncast options
      owncast = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };
    };
    config.my.owncast.domain = lib.mkDefault "live.${config.my.domain}";
  };
}