{
  flake.modules.nixos.headplane = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      "headscale/domain" = { };
      "headplane/cookie_secret" = { };

      "headplane/oidc/issuer" = { };
      "headplane/oidc/client_id" = { };
      "headplane/oidc/client_secret" = { };
    };

    # Configuration
    services.headplane = {
      enable = true;

      settings = {
        # File paths
        oidc.user_storage_file = "/opt/apps/headplane/users.json";

        # Cookie secret
        server.cookie_secret_path = config.sops.secrets."headplane/cookie_secret".path;

        # OIDC configuration
        oidc = {
          issuer = "${config.sops.secrets."headplane/oidc/issuer"}";
          client_id = "${config.sops.secrets."headplane/oidc/client_id"}";
          client_secret_path = config.sops.secrets."headplane/oidc/client_secret".path;
        };
      };
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        routers.vaultwarden = {
          service = "headplane";
          entrypoints = "websecure";
          rule = "Host(`${config.sops.secrets."headplane/domain"}`)";
          tls.certresolver = "letsencrypt";
        };

        services.headplane.loadbalancer.servers.url = "http://127.0.0.1:3000";
      };
    };
  };
}