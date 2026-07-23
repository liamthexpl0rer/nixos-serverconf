{
  flake.modules.nixos.keycloak = { config, ... }: {
    services.keycloak = {
      enable = true;

      settings = {
        hostname = config.my.keycloak.domain;

        http-host = "127.0.0.1";
        http-port = 7080;
        https-port = 7443;
        http-enabled = true;
        proxy-headers = "xforwarded";
      };

      database = {
        type = "postgresql";
        createLocally = true;
      };
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        # Keycloak router
        routers.keycloak = {
          service = "keycloak";
          entrypoints = "websecure";
          rule = "Host(`${config.my.keycloak.domain}`)";
          tls.certresolver = "letsencrypt";
        };

        # Keycloak service
        services.keycloak.loadbalancer.servers = [{ url = "http://localhost:${toString config.services.keycloak.settings.http-port}"; }];
      };
    };
  };
}