{
  flake.modules.nixos.headscale = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      "headscale/oidc/client_secret".owner = "headscale";
      "headscale/oidc/client_secret_digest" = { };
      "headscale/api_key".owner = "headscale";

      "headplane/cookie_secret".owner = "headscale";
      "headplane/oidc/client_secret".owner = "headscale";
      "headplane/oidc/client_secret_digest" = { };
    };

    # Open required network ports
    networking.firewall.allowedTCPPorts = [
      3478
      50443
    ];

    # OIDC Configuration
    services.authelia.instances.main.enable = true;
    my.authelia.oidcClients = [
      {
        client_id = "headscale";
        client_name = "Headscale";
        client_secret = config.sops.placeholder."headscale/oidc/client_secret_digest";
        public = false;
        authorization_policy = "admin_only";
        require_pkce = true;
        pkce_challenge_method = "S256";
        redirect_uris = [ "https://${config.my.headscale.domain}:8443/oidc/callback" ];
        scopes = [
          "openid"
          "profile"
          "email"
        ];
      }
      {
        client_id = "headplane";
        client_name = "Headplane";
        client_secret = config.sops.placeholder."headplane/oidc/client_secret_digest";
        public = false;
        authorization_policy = "admin_only";
        require_pkce = true;
        pkce_challenge_method = "S256";
        redirect_uris = [ "https://${config.my.headplane.domain}/admin/oidc/callback" ];
        scopes = [
          "openid"
          "profile"
          "email"
        ];
      }
    ];

    # Headscale
    services.headscale = {
      enable = true;
      port = 8181;

      settings = {
        server_url = "https://${config.my.headscale.domain}:8443";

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
            "10.0.20.1"
            "fdfc:c648:4940:14::1"
          ];
        };

        # OIDC configuration
        oidc = {
          pkce.enabled = true;
          issuer = "https://${config.my.authelia.domain}";
          client_id = "headscale";
          client_secret_path = config.sops.secrets."headscale/oidc/client_secret".path;
        };
      };
    };

    # Headplane
    services.headplane = {
      enable = true;

      settings = {
        # Server configuration
        server = {
          cookie_secret_path = config.sops.secrets."headplane/cookie_secret".path;
          base_url = "https://${config.my.headplane.domain}";
        };
        
        # Headscale API connection
        headscale.api_key_path = config.sops.secrets."headscale/api_key".path;

        # OIDC configuration
        oidc = {
          use_pkce = true;
          issuer = "https://${config.my.authelia.domain}";
          client_id = "headplane";
          client_secret_path = config.sops.secrets."headplane/oidc/client_secret".path;
        };
      };
    };

    # Traefik Proxy
    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        routers = {
          # Headscale router
          headscale = {
            service = "headscale";
            entrypoints = [ "websecure-8443" ];
            rule = "Host(`${config.my.headscale.domain}`)";
          };

          # Headplane router
          headplane = {
            service = "headplane";
            entrypoints = "websecure";
            rule = "Host(`${config.my.headplane.domain}`) && PathPrefix(`/admin`)";
          };
        };
        services = {
          # Headscale service
          headscale.loadbalancer.servers = [
            { url = "http://localhost:${toString config.services.headscale.port}"; }
          ];

          # Headplane service
          headplane.loadbalancer.servers = [
            { url = "http://localhost:${toString config.services.headplane.settings.server.port}"; }
          ];
        };
      };
    };
  };
}
