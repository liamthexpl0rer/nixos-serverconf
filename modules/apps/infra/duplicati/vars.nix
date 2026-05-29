{
  flake.modules.nixos.duplicati = { lib, config, ... }: {
    options.my = {
      # Duplicati options
      duplicati = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };
    };
    config.my.duplicati.domain = lib.mkDefault "backup.${config.my.domain}";
  };
}