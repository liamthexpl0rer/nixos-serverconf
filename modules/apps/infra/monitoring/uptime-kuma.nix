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
          entryPoints = [ "websecure" ];
          rule = "Host(`${config.my.uptime-kuma.domain}`)";
        };

        services.uptime-kuma.loadBalancer.servers = [
          { url = "http://localhost:${config.services.uptime-kuma.settings.PORT}"; }
        ];
      };
    };
  };
}
