{
  flake.modules.nixos.nextcloud = { lib, config, ... }: {
    options.my = {
      # Global mail options
      mail = lib.mkOption {
        type = lib.types.submodule {
          options = {
            # SMTP options
            smtp = lib.mkOption {
              type = lib.types.submodule {
                options = {
                  from_address = lib.mkOption { type = lib.types.str; };
                  from_domain = lib.mkOption { type = lib.types.str; };
                  host = lib.mkOption { type = lib.types.str; };
                  port = lib.mkOption { type = lib.types.int; };
                };
              };
            };
          };
        };
      };

      # Nextcloud options
      nextcloud = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };

      # Onlyoffice options
      onlyoffice = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };
    };
    config.my.nextcloud.domain = lib.mkDefault "cloud.${config.my.domain}";
    config.my.onlyoffice.domain = lib.mkDefault "office.${config.my.domain}";
  };
}