{
  flake.modules.nixos.headscale = { config, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # Headplane configuration
        "headplane/server/cookie_secret" = { };
        "headplane/headscale/public_url" = { };
        "headplane/headscale/api_key" = { };

        # OIDC configuration
        "headplane/oidc/issuer" = { };
        "headplane/oidc/client_id" = { };
        "headplane/oidc/client_secret" = { };
        "headplane/oidc/redirect_uri" = { };
      };
      # YAML file
      templates."headplane.yaml".content = ''
        server:
          host: "0.0.0.0"
          port: 3000
          cookie_secret: ${config.sops.placeholder."headplane/server/cookie_secret"}
          cookie_secure: true

        headscale:
          url: "http://headscale-server-1:8080"
          public_url: ${config.sops.placeholder."headplane/headscale/public_url"}
          config_path: "/etc/headscale/config.yaml"
          config_strict: true

        integration:
          docker:
            enabled: true
            container_label: "me.tale.headplane.target=headscale"
            socket: "unix:///var/run/docker.sock"

        oidc:
          issuer: ${config.sops.placeholder."headplane/oidc/issuer"}
          client_id: ${config.sops.placeholder."headplane/oidc/client_id"}
          client_secret: ${config.sops.placeholder."headplane/oidc/client_secret"}
          disable_api_key_login: true
          token_endpoint_auth_method: "client_secret_post"
          headscale_api_key: ${config.sops.placeholder."headplane/headscale/api_key"}
          redirect_uri: ${config.sops.placeholder."headplane/oidc/redirect_uri"}
          user_storage_file: "/var/lib/headplane/users.json"
      '';
    };
  };
}