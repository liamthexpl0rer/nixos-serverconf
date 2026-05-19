{
  flake.modules.nixos.authentik = { lib, config, ... }: {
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
      authentik = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };
    };
    config.my.authentik.domain = lib.mkDefault "auth.${config.my.domain}";
  };
}