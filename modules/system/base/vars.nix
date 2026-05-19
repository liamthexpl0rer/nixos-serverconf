{
  flake.modules.nixos.base = { lib, ... }: {
    options.my = {
      domain = lib.mkOption { type = lib.types.str; default = "example.com"; };
    };
  };
}