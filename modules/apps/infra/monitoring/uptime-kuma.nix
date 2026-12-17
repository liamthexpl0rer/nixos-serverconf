{
  flake.modules.nixos.uptime-kuma = { config, ... }: {
    services.uptime-kuma = {
      enable = true;
      settings = {
        HOST = "localhost";
        PORT = "3001";
      };
    };

    # Traefik Proxy
    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        routers.uptime-kuma = {
          service = "uptime-kuma";
          entrypoints = [ "websecure" ];
          rule = "Host(`${config.my.uptime-kuma.domain}`)";
        };

        services.uptime-kuma.loadbalancer.servers = [
          { url = "http://localhost:${config.services.uptime-kuma.settings.PORT}"; }
        ];
      };
    }; 
  };
}