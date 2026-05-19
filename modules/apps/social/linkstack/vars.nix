{
  flake.modules.nixos.linkstack = { lib, config, ... }: {
    options.my = {
      # Global mail options
      mail = lib.mkOption {
        type = lib.types.submodule {
          options = {
            contact = lib.mkOption { type = lib.types.str; };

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

      # Linkstack options
      linkstack = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };
    };
    config.my.linkstack.domain = lib.mkDefault "linkstack.${config.my.domain}";
  };
}