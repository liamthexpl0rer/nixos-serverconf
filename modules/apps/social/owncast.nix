{
  # Work in progress...
  flake.modules.nixos.owncast = { config, ... }: {
    # Open required network ports
    networking.firewall.allowedTCPPorts = [ 1935 ];

    # Configuration
    services.owncast = {
      enable = true;
      port = 8839;
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      # WebUI (HTTP)
      http = {
        # Owncast router
        routers.owncast = {
          service = "owncast";
          entrypoints = "websecure";
          rule = "Host(`${config.my.owncast.domain}`)";
          tls.certresolver = "letsencrypt";
        };

        # Owncast service
        services.owncast.loadbalancer.servers = [{ url = "http://localhost:${toString config.services.owncast.port}"; }];
      };

      # RTMP (TCP)
      tcp = {
        routers.owncast-rtmp = {
          service = "owncast-rtmp";
          entrypoints = "websecure";
          rule = "HostSNI(`*`)";
        };

        # TCP service
        services.owncast-rtmp.loadbalancer.server.address = "localhost:${toString config.services.owncast.rtmp-port}";
      };
    };
  };
}