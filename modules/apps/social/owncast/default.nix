{
  # Work in progress...
  flake.modules.nixos.owncast = { config, ... }: {
    # Owncast variables
    my.owncast.domain = "nak-live.test.liamthexpl0rer.de";

    # Configuration
    services.owncast = {
      enable = true;
      dataDir = "/opt/apps/owncast";
    };

    # Traefik Proxy (TCP router for RTMP needed)
    services.traefik.dynamicConfigOptions = {
      http = {
        # Owncast router
        routers.owncast = {
          service = "owncast";
          entrypoints = "websecure";
          rule = "Host(`${config.my.owncast.domain}`)";
          tls.certresolver = "letsencrypt";
        };

        # Owncast service
        services.owncast.loadbalancer.servers.url = "http://127.0.0.1:8080";
      };
    };
  };
}