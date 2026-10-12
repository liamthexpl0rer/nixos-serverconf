{
  flake.modules.nixos.monitoring = { config, ... }: {
    # SOPS secrets
    sops.secrets."monitoring/prometheus/credentials" = {
      owner = "traefik";
    };

    services.prometheus = {
      enable = true;
      port = 9001;

      extraFlags = [ "--web.enable-remote-write-receiver" ];
    };

    # Traefik Proxy
    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        routers.prometheus = {
          service = "prometheus";
          entrypoints = [ "websecure" ];
          middlewares = [ "prometheus-auth@file" ];
          rule = "Host(`${config.my.prometheus.domain}`)";
        };

        services.prometheus.loadbalancer.servers = [
          { url = "http://127.0.0.1:${toString config.services.prometheus.port}"; }
        ];

        middlewares.prometheus-auth.basicAuth.usersFile =
          config.sops.secrets."monitoring/prometheus/credentials".path;
      };
    };
  };
}
