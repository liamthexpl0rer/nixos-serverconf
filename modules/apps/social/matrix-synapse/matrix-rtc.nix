{
  flake.modules.nixos.synapse = { config, ... }: {
    # SOPS secrets & templates
    sops = {
      secrets."synapse/secret/livekit_api_key" = { };
      templates."synapse-livekit-secret.txt".content = ''
        matrix: ${config.sops.placeholder."synapse/secret/livekit_api_key"}
      '';
    };

    services.matrix-synapse.settings = {
      # Element Call/MatrixRTC
      matrix_rtc.transports = [
        {
          type = "livekit";
          livekit_service_url = "https://${config.my.synapse.domain}/livekit/jwt";
        }
      ];

      # Experimental features
      experimental_features = {
        msc3266_enabled = true;
        msc4222_enabled = true;
      };
    };

    # MatrixRTC
    services.livekit = {
      enable = true;
      openFirewall = true;
      keyFile = config.sops.templates."synapse-livekit-secret.txt".path;
      settings = {
        room.auto_create = false;
        rtc.use_external_ip = true;
      };
    };
    services.lk-jwt-service = {
      enable = true;
      port = 8666;
      keyFile = config.sops.templates."synapse-livekit-secret.txt".path;
      livekitUrl = "wss://${config.my.synapse.domain}/livekit/sfu";
    };

    # Fix for missing environment variable (needs PR)
    systemd.services.lk-jwt-service.environment = {
      LIVEKIT_FULL_ACCESS_HOMESERVERS = config.my.synapse.server_name;
    };

    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        middlewares = {
          strip-livekit-jwt.stripPrefix.prefixes = [ "/livekit/jwt" ];
          strip-livekit-sfu.stripPrefix.prefixes = [ "/livekit/sfu" ];
        };
        routers = {
          # MatrixRTC/Livekit routers
          synapse-livekit-jwt = {
            service = "synapse-livekit-jwt";
            entryPoints = [ "websecure" ];
            rule = "Host(`${config.my.synapse.domain}`) && PathPrefix(`/livekit/jwt`)";
            middlewares = [ "strip-livekit-jwt" ];
          };
          synapse-livekit-sfu = {
            service = "synapse-livekit-sfu";
            entryPoints = [ "websecure" ];
            rule = "Host(`${config.my.synapse.domain}`) && PathPrefix(`/livekit/sfu`)";
            middlewares = [ "strip-livekit-sfu" ];
          };
        };
        services = {
          # MatrixRTC/Livekit services
          synapse-livekit-jwt.loadBalancer.servers = [
            { url = "http://localhost:${toString config.services.lk-jwt-service.port}"; }
          ];
          synapse-livekit-sfu.loadBalancer.servers = [
            { url = "http://localhost:${toString config.services.livekit.settings.port}"; }
          ];
        };
      };
    };
  };
}
