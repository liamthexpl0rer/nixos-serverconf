{
  flake.modules.nixos.duplicati = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      "duplicati/domain" = { };
    };

    # Configuration
    services.duplicati = {
      enable = true;

      # Maybe I will add something here (encryption key?)
      parameters = '''';
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        # Duplicati router
        routers.duplicati = {
          service = "duplicati";
          entrypoints = "websecure";
          rule = "Host(`${config.sops.placeholder."duplicati/domain"}`)";
          middlewares = [
            "authentik@file"
            "crowdsec@file"
            "default@file"
          ];
          tls.certresolver = "letsencrypt";
        };

        # Duplicati service
        services.duplicati.loadbalancer.servers.url = "http://127.0.0.1:8200";
      };
    };
  };
}