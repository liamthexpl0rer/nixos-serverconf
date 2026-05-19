{
  flake.modules.nixos.synapse = { lib, config, ... }: {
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

      # Synapse options
      synapse = lib.mkOption {
        type = lib.types.submodule {
          options = {
            domain = lib.mkOption { type = lib.types.str; };
            server_name = lib.mkOption { type = lib.types.str; };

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
    config.my.synapse.domain = lib.mkDefault "chat.${config.my.domain}";
    config.my.synapse.server_name = lib.mkDefault config.my.domain;
  };
}