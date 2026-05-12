{
  flake.modules.nixos.nginx = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      "nginx/domain" = { };
      "synapse/domain" = { };
    };

    services.nginx = {
      enable = true;

      virtualHosts.localhost = {
        config = ''
          listen    127.0.0.1:8888 default_server;
        '';

        locations = {
          "/.well-known/matrix/server" = {
            extraConfig = ''
              access_log off;
              add_header Access-Control-Allow-Origin *;
              default_type application/json;
              return 200 '{"m.server": "${config.sops.secrets."synapse/domain"}:443"}';
            '';
          };
          "/.well-known/matrix/client" = {
            extraConfig = ''
              access_log off;
              add_header Access-Control-Allow-Origin *;
              default_type application/json;
              return 200 '{
                 "m.homeserver": {
                      "base_url": "https://${config.sops.secrets."synapse/domain"}"
                 }
              }';
            '';
          };
        };
      };
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        # NGINX router
        routers.nginx = {
          service = "nginx";
          entrypoints = "websecure";
          rule = "Host(`${config.sops.secrets."nginx/domain"}`)";
          tls.certresolver = "letsencrypt";
        };

        # NGINX service
        services.nginx.loadbalancer.servers.url = "http://127.0.0.1:8888";
      };
    };
  };
}