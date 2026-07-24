{
  flake.modules.nixos.keycloak = { pkgs, config, ... }: {
    # SOPS secrets
    sops.secrets = {
      # Keycloak secrets
      "keycloak/adminpw" = { };
    };

    # Configuration
    services.keycloak = {
      enable = true;
      plugins = with pkgs.keycloak.plugins; [
        junixsocket-common
        junixsocket-native-common
      ];
      initialAdminPassword = "REPLACE_ME";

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
        createLocally = false;
        host = "/var/run/postgresql";
      };

      runtime = {
        enable = true;
        bootstrapAdminPasswordFile = config.sops.secrets."keycloak/adminpw".path;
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