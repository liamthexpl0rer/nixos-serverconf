{
  flake.modules.nixos.headscale = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      "headscale/domain" = { };
      "headscale/oidc/issuer" = { };
      "headscale/oidc/client_id" = { };
      "headscale/oidc/client_secret" = { owner = "headscale"; };
    };

    services.headscale = {
      enable = true;
      settings = {
        # File paths
        database.sqlite.path = "/opt/apps/headscale/db.sqlite";
        derp.server.private_key_path = "/opt/apps/headscale/derp_server_private.key";
        noise.private_key_path = "/opt/apps/headscale/noise_private.key";

        # Prefixes
        prefixes = {
          v4 = "100.64.0.0/10";
          v6 = "fd7a:115c:a1e0::/48";
        };

        # DNS configuration
        dns = {
          magic_dns = false;
          nameservers.global = [
            "49.12.67.122"
            "91.99.154.175"
            "2a01:4f8:c013:29d::122"
            "2a01:4f8:c010:8c35::175"
            "10.0.10.1"
          ];
        };

        # OIDC configuration
        oidc = {
          issuer = "${config.sops.secrets."headscale/oidc/issuer"}";
          client_id = "${config.sops.secrets."headscale/oidc/client_id"}";
          client_secret_path = "${config.sops.secrets."headscale/oidc/issuer".path}";
        };
      };
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        # Headscale router
        routers.headscale = {
          service = "headscale";
          entrypoints = "websecure";
          rule = "Host(`${config.sops.secrets."headscale/domain"}`)";
          tls.certresolver = "letsencrypt";
        };

        # Headscale service
        services.headscale.loadbalancer.servers.url = "http://127.0.0.1:8080";
      };
    };
  };
}