{
  flake.modules.nixos.headscale = { lib, config, ... }: {
    options.my = {
      # Headscale options
      headscale = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };

            # OIDC options
            oidc = lib.mkOption {
              type = lib.types.submodule {
                options = {
                  issuer = lib.mkOption { type = lib.types.str; };
                  client_id = lib.mkOption { type = lib.types.str; };
                };
              };
              default = {};
            };
          };
        };
      };

      # Headplane options
      headplane = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };

            # OIDC options
            oidc = lib.mkOption {
              type = lib.types.submodule {
                options = {
                  issuer = lib.mkOption { type = lib.types.str; };
                  client_id = lib.mkOption { type = lib.types.str; };
                };
              };
              default = {};
            };
          };
        };
      };
    };
    config.my.headscale.domain = lib.mkDefault "headscale.${config.my.domain}";
    config.my.headplane.domain = lib.mkDefault config.my.headscale.domain;
  };
}