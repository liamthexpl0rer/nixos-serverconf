{
  flake.modules.nixos.traefik = { config, ... }: {
    services.traefik = {
      enable = true;

      # Configuration
      staticConfigOptions = {
        global = {
          sendAnonymousUsage = false;
        };
        log = {
          level = "INFO";
          filePath = "${config.services.traefik.dataDir}/traefik.log";
        };
        accessLog = {
          filePath = "/var/log/traefik/access.log";
        };

        # Plugins
        experimental.plugins = {
          crowdsec-bouncer = {
            moduleName = "github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin";
            version = "v1.6.0";
          };
          geoblock = {
            moduleName = "github.com/PascalMinder/geoblock";
            version = "v0.2.5";
          };
        };

        # Entrypoints
        entrypoints = {
          web = {
            address = ":80";
            http.middlewares = [
              "default@file"
              # "crowdsec@file"
            ];
          };
          websecure = {
            address = ":443";
            http.middlewares = [
              "default@file"
              # "crowdsec@file"
            ];
          };
        };
        serversTransport = {
          insecureSkipVerify = true;
        };

        # Certificate resolvers
        certificatesResolvers = {
          letsencrypt.acme = {
            storage = "/opt/apps/traefik/certs/acme.json";
            caServer = "https://acme-v02.api.letsencrypt.org/directory";
            httpchallenge.entrypoint = "web";
          };
          letsencrypt-staging.acme = {
            storage = "/opt/apps/traefik/certs/acme.json";
            caServer = "https://acme-staging-v02.api.letsencrypt.org/directory";
            httpchallenge.entrypoint = "web";
          };
        };
      };
    };
  };
}