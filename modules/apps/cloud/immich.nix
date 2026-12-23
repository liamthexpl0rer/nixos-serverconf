{
  flake.modules.nixos.immich =
    { config, ... }:
    let
      cfg = config.services.immich;
    in
    {
      # Secrets
      sops.secrets = {
        "immich/oidc/client_secret" = { };
        "immich/oidc/client_secret_digest" = { };
      };

      # OIDC Configuration
      services.authelia.instances.main.enable = true;
      my.authelia.oidcClients = [
        {
          client_id = cfg.user;
          client_name = "Immich";
          client_secret = config.sops.placeholder."immich/oidc/client_secret_digest";
          token_endpoint_auth_method = "client_secret_basic";
          public = false;
          authorization_policy = "admin_only";
          require_pkce = true;
          pkce_challenge_method = "S256";
          redirect_uris = [
            "app.immich:///oauth-callback"
            "https://${config.my.immich.domain}/auth/login"
            "https://${config.my.immich.domain}/user-settings"
          ];
          scopes = [
            "openid"
            "profile"
            "email"
          ];
        }
      ];

      services.immich = {
        enable = true;
        settings = {
          oauth = {
            enabled = true;
            clientId = cfg.user;
            clientSecret._secret = config.sops.secrets."immich/oidc/client_secret".path;
            issuerUrl = "https://${config.my.authelia.domain}";
            endSessionEndpoint = "https://${config.my.authelia.domain}/logout?rd=https://${config.my.immich.domain}/";
          };
        };
      };

      # Traefik Proxy
      services.traefik = {
        enable = true;
        dynamicConfigOptions.http = {
          routers.immich = {
            service = "immich";
            entryPoints = [ "websecure" ];
            rule = "Host(`${config.my.immich.domain}`)";
          };

          services.immich.loadBalancer.servers = [
            { url = "http://localhost:${toString cfg.port}"; }
          ];
        };
      };
    };
}
