{
  flake.modules.nixos.duplicati = { config, pkgs, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        "duplicati/secret" = { };
      };
      templates."duplicati.env".content = ''
        SETTINGS_ENCRYPTION_KEY=${config.sops.placeholder."duplicati/secret"}
      '';
    };

    # ACLs for accessing files
    systemd.services.duplicati.serviceConfig = {
      AmbientCapabilities = [ "CAP_DAC_READ_SEARCH" ];
      CapabilityBoundingSet = [ "CAP_DAC_READ_SEARCH" ];
    };

    # Set environment variables
    systemd.services.duplicati.serviceConfig = {
      EnvironmentFile = config.sops.templates."duplicati.env".path;
    };

    # Configuration
    services.duplicati = {
      enable = true;
      parameters = ''
        --webservice-allowedhostnames=${config.my.duplicati.domain}
      '';
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        # Duplicati router
        routers.duplicati = {
          service = "duplicati";
          entrypoints = "websecure";
          rule = "Host(`${config.my.duplicati.domain}`)";
          middlewares = [ "duplicati-oidc@file" ];
          tls.certresolver = "letsencrypt";
        };

        # Duplicati service
        services.duplicati.loadbalancer.servers = [{ url = "http://localhost:8200"; }];
      };
    };
  };
}