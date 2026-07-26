{
  flake.modules.nixos.duplicati = { config, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
          "duplicati/oidc/traefik_secret" = { };
          "duplicati/oidc/client_secret" = { };
      };
      templates."duplicati-oidc.env" = {
        content = ''
          DUPLICATI_TRAEFIK_SECRET=${config.sops.placeholder."duplicati/oidc/traefik_secret"}
          DUPLICATI_CLIENT_SECRET=${config.sops.placeholder."duplicati/oidc/client_secret"}
        '';
        owner = "traefik";
      };
    };

    systemd.services.traefik.serviceConfig.EnvironmentFile = [
      config.sops.templates."duplicati-oidc.env".path
    ];

    # OIDC Client configuration
    services.keycloak.runtime = {
      enable = true;

      openid_clients.duplicati = {
        realm = "nixos";
        client_id = "duplicati";
        name = "Duplicati SSO";
        access_type = "CONFIDENTIAL";
        client_secretFile = config.sops.secrets."duplicati/oidc/client_secret".path;
        valid_redirect_uris = [ "https://${config.my.duplicati.domain}/oidc/callback" ];
        web_origins = [ "https://${config.my.duplicati.domain}" ];
        standard_flow_enabled = true;
        pkce_code_challenge_method = "S256";
      };
    };

    # OIDC Traefik middleware
    services.traefik.dynamicConfigOptions = {
      http.middlewares.duplicati-oidc.plugin.traefik-oidc-auth = {
         Secret = ''{{ env "DUPLICATI_TRAEFIK_SECRET" }}'';
         Provider = {
           Url = "https://${config.my.keycloak.domain}/realms/nixos";
           ClientId = config.services.keycloak.runtime.openid_clients.duplicati.client_id;
           ClientSecret = ''{{ env "DUPLICATI_CLIENT_SECRET" }}'';
           UsePkce = true;
         };
         Scopes = ["openid" "profile" "email"];
      };
    };
  };
}