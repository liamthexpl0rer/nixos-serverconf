{
  flake.modules.nixos.owncast = { config, ... }: {
    # Open required network ports
    networking.firewall.allowedTCPPorts = [ 1935 ];

    # Configuration
    services.owncast = {
      enable = true;
      port = 8839;
    };

    # Traefik Proxy
    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        # Owncast router
        routers.owncast = {
          service = "owncast";
          entrypoints = "websecure";
          rule = "Host(`${config.my.owncast.domain}`)";
        };

        # Owncast service
        services.owncast.loadbalancer.servers = [
          { url = "http://localhost:${toString config.services.owncast.port}"; }
        ];
      };
    };
  };
}
