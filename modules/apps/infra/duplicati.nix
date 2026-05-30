{
  flake.modules.nixos.duplicati = { config, ... }: {
    # Configuration
    services.duplicati = {
      enable = true;
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        # Duplicati router
        routers.duplicati = {
          service = "duplicati";
          entrypoints = "websecure";
          rule = "Host(`${config.my.duplicati.domain}`)";
          middlewares = [ "authentik@file" ];
          tls.certresolver = "letsencrypt";
        };

        # Duplicati service
        services.duplicati.loadbalancer.servers = [{ url = "http://localhost:8200"; }];
      };
    };
  };
}