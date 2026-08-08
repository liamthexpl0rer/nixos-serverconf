{
  flake.modules.nixos.headscale = { config, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        "headscale/oidc/client_secret" = { owner = "headscale"; };
        "headscale/api_key" = { owner = "headscale"; };

        "headplane/cookie_secret" = { owner = "headscale"; };
        "headplane/oidc/client_secret" = { owner = "headscale"; };
        "headplane/oidc/client_secret_digest" = { };
      };
      templates."headplane-oidc-client.yaml" = {
        owner = config.services.authelia.instances.main.user;
        content = ''
          identity_providers:
            oidc:
              clients:
                - client_id: 'headplane'
                  client_name: 'Headplane'
                  client_secret: '${config.sops.placeholder."headplane/oidc/client_secret_digest"}'
                  public: false
                  authorization_policy: 'one_factor'
                  require_pkce: true
                  pkce_challenge_method: 'S256'
                  token_endpoint_auth_method: 'client_secret_post'
                  redirect_uris:
                    - 'https://${config.my.headplane.domain}/admin/oidc/callback'
                  scopes: ['openid', 'profile', 'email', 'groups']
        '';
      };
    };

    # Open required network ports
    networking.firewall.allowedTCPPorts = [ 3478 50443 ];

    # OIDC Client configuration
    services.keycloak.runtime = {
      enable = true;
      openid_clients = {
        headscale = {
          realm = "nixos";
          client_id = "headscale";
          name = "Headscale SSO";
          access_type = "CONFIDENTIAL";
          client_secretFile = config.sops.secrets."headscale/oidc/client_secret".path;
          valid_redirect_uris = [ "https://${config.my.headscale.domain}:8443/oidc/callback" ];
          web_origins = [ "https://${config.my.headscale.domain}:8443" ];
          standard_flow_enabled = true;
          pkce_code_challenge_method = "S256";
        };
        headplane = {
          realm = "nixos";
          client_id = "headplane";
          name = "Headplane SSO";
          access_type = "CONFIDENTIAL";
          client_secretFile = config.sops.secrets."headplane/oidc/client_secret".path;
          valid_redirect_uris = [ "https://${config.my.headplane.domain}/admin/oidc/callback" ];
          web_origins = [ "https://${config.my.headplane.domain}" ];
          standard_flow_enabled = true;
          pkce_code_challenge_method = "S256";
        };
      };
    };
    services.authelia.instances.main = {
      enable = true;
      settingsFiles = [ config.sops.templates."headplane-oidc-client.yaml".path ];
    };

    # Headscale
    services.headscale = {
      enable = true;
      port = 8111;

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
            "10.0.10.1"
          ];
        };

        # OIDC configuration
        oidc = {
          pkce.enabled = true;
          issuer = "https://${config.my.keycloak.domain}/realms/nixos";
          client_id = config.services.keycloak.runtime.openid_clients.headscale.client_id;
          client_secret_path = config.sops.secrets."headscale/oidc/client_secret".path;
        };
      };
    };

    # Headplane
    services.headplane = {
      enable = true;

      settings = {
        # Cookie secret
        server.cookie_secret_path = config.sops.secrets."headplane/cookie_secret".path;

        # OIDC configuration
        oidc = {
          use_pkce = true;
          issuer = "https://${config.my.authelia.domain}";
          client_id = "headplane";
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
            entrypoints = [ "websecure-8443" ];
            rule = "Host(`${config.my.headscale.domain}`)";
          };
          headplane = {
            service = "headplane";
            entrypoints = "websecure";
            rule = "Host(`${config.my.headplane.domain}`) && PathPrefix(`/admin`)";
          };
        };

        services.headscale.loadbalancer.servers = [{ url = "http://localhost:${toString config.services.headscale.port}"; }];
        services.headplane.loadbalancer.servers = [{ url = "http://localhost:${toString config.services.headplane.settings.server.port}"; }];
      };
    };
  };
}