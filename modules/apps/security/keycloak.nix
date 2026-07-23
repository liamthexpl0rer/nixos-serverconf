{
  flake.modules.nixos.keycloak = { config, ... }: {
    services.keycloak = {
      enable = true;

      settings = {
        http-port = 7080;
        https-port = 7443;
        hostname = config.my.keycloak.domain;
      };

      database = {
        type = "postgresql";
        createLocally = false;
        host = "/var/run/postgresql";
      };
    };

    # Postgres Configuration
    services.postgresql = {
      enable = true;

      ensureUsers = [{ name = "keycloak"; ensureDBOwnership = true; }];
      ensureDatabases = [ "keycloak" ];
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