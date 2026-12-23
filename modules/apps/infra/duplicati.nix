{
  flake.modules.nixos.duplicati = { config, ... }: {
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

      # Needs to be fixed upstream
      StateDirectoryMode = "0700";
    };

    # Configuration
    services.duplicati = {
      enable = true;
      parameters = ''
        --webservice-allowedhostnames=*
      '';
    };

    # Authelia ForwardAuth
    services.authelia.instances.main.enable = true;

    # Traefik Proxy
    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        # Duplicati router
        routers.duplicati = {
          service = "duplicati";
          entryPoints = [ "websecure" ];
          rule = "Host(`${config.my.duplicati.domain}`)";
          middlewares = [ "authelia@file" ];
          tls.certresolver = "letsencrypt";
        };

        # Duplicati service
        services.duplicati.loadBalancer.servers = [ { url = "http://localhost:8200"; } ];
      };
    };
  };
}
