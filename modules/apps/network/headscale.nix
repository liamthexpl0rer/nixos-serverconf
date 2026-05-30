{
  flake.modules.nixos.headscale = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      "headscale/oidc/client_id" = { owner = "headscale"; };
      "headscale/oidc/client_secret" = { owner = "headscale"; };
      "headscale/api_key" = { owner = "headscale"; };

      "headplane/cookie_secret" = { owner = "headscale"; };
      "headscale/oidc/client_id" = { owner = "headscale"; };
      "headplane/oidc/client_secret" = { owner = "headscale"; };
    };

    # Variables
    my = {
      headscale.oidc = {
        issuer = "http://localhost:9000/application/o/headscale";
        client_id = "46JBwN2cs2K3KwtcNzUBfsw6FBhpVY68PmMvuu10";
      };
      headplane.oidc = {
        issuer = "http://localhost:9000/application/o/headplane";
        client_id = "ANefj6QtO4yAZWJWt5DVphMqRKtB9MUTfHSVbQYR";
      };
    };

    # Headscale
    services.headscale = {
      enable = true;
      settings = {
        # File paths
        database.sqlite.path = "/var/lib/headscale/db.sqlite";
        derp.server.private_key_path = "/var/lib/headscale/derp_server_private.key";
        noise.private_key_path = "/var/lib/headscale/noise_private.key";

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
          issuer = config.my.headscale.oidc.issuer;
          client_id = config.sops.secrets."headscale/oidc/client_id".path;
          client_secret_path = config.sops.secrets."headscale/oidc/client_secret".path;
        };
      };
    };

    # Headplane
    services.headplane = {
      enable = true;

      settings = {
        # File paths
        oidc.user_storage_file = "/var/lib/headplane/users.json";

        # Cookie secret
        server.cookie_secret_path = config.sops.secrets."headplane/cookie_secret".path;

        # OIDC configuration
        oidc = {
          issuer = config.my.headplane.oidc.issuer;
          client_id = config.sops.secrets."headplane/oidc/client_id".path;
          client_secret_path = config.sops.secrets."headplane/oidc/client_secret".path;
          headscale_api_key_path = config.sops.secrets."headscale/api_key".path;
        };
      };
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        routers = {
          headscale = {
            service = "headscale";
            entrypoints = [ "websecure" ];
            rule = "Host(`${config.my.headscale.domain}`)";
            tls.certresolver = "letsencrypt";
          };
          headplane = {
            service = "headplane";
            entrypoints = "websecure";
            rule = "Host(`${config.my.headplane.domain}`) && PathPrefix(`/admin`)";
            tls.certresolver = "letsencrypt";
          };
        };

        services.headscale.loadbalancer.servers = [{ url = "http://localhost:${toString config.services.headscale.port}"; }];
        services.headplane.loadbalancer.servers = [{ url = "http://localhost:${toString config.services.headplane.settings.server.port}"; }];
      };
    };
  };
}