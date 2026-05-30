{
  # Work in progress...
  flake.modules.nixos.owncast = { config, ... }: {
    # Configuration
    services.owncast = {
      enable = true;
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
        services.owncast.loadbalancer.servers = [
          {url = "http://localhost:8080";}
        ];
      };
    };
  };
}