{
  flake.modules.nixos.murmur = { config, ... }: {
    # Request TLS certificate
    security.acme.certs."${config.my.murmur.domain}" = {
      group = "murmur";
      reloadServices = [ "murmur.service" ];
    };

    # Murmur configuration
    services.murmur = {
      enable = true;
      openFirewall = true;
      tls.useACMEHost = config.my.murmur.domain;
    };
  };
}
