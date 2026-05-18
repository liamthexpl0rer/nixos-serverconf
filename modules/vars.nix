# modules/vars.nix
{ lib, ... }: {
  options.my = {
    # Mail options
    mail = lib.mkOption {
      type = lib.types.submodule {
        options = {
          contact = lib.mkOption {
            type    = lib.types.str;
            default = "liamthexpl0rer@l14mx.de";
          };

          # SMTP options
          smtp = lib.mkOption {
            type = lib.types.submodule {
              options = {
                from = lib.mkOption {
                  type    = lib.types.str;
                  default = "noreply@liamthexpl0rer.de";
                };

                host = lib.mkOption {
                  type    = lib.types.str;
                  default = "smtp.lettermint.co";
                };

                port = lib.mkOption {
                  type    = lib.types.int;
                  default = 587;
                };
              };
            };
          };
        };
      };
    };

    # The SLD for all services
    domain = lib.mkOption {
      type = lib.types.str;
      default = "test.liamthexpl0rer.de";
    };
  };
}
