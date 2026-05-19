{
  flake.modules.nixos.vaultwarden = { lib, config, ... }: {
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

      # Vaultwarden options
      vaultwarden = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
          };
        };
      };
    };
    config.my.vaultwarden.domain = lib.mkDefault "vault.${config.my.domain}";
  };
}