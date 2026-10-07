{
  flake.modules.nixos.jitsi-meet = { config, ... }: {
    # OIDC configuration
    my.authelia.oidcClients = [
      {
        client_id = "jitsi";
        client_name = "Jitsi Meet";
        public = true;
        authorization_policy = "admin_only";
        require_pkce = true;
        pkce_challenge_method = "S256";
        redirect_uris = [ "https://${config.my.jitsi-meet.domain}/static/sso.html" ];
        scopes = [ "openid" ];
        response_types = [ "code" ];
        grant_types = [ "authorization_code" ];
        token_endpoint_auth_method = "none";
        access_token_signed_response_alg = "RS256";
      }
    ];

    services = {
      jitsi-meet = {
        enable = true;
        hostName = config.my.jitsi-meet.domain;
        prosody.lockdown = true;
        secureDomain = {
          enable = true;
          authentication = "token";
        };

        # Configuration
        config = {
          enableWelcomePage = false;
          prejoinPageEnabled = true;
          defaultLang = "de";

          # Authentication
          tokenAuthUrl = "https://${config.my.authelia.domain}/api/oidc/authorization?client_id=jitsi&response_type=code&scope=openid&state={state}&redirect_uri=https://${config.my.jitsi-meet.domain}/static/sso.html&code_challenge={code_challenge}&code_challenge_method=S256";
          tokenAuthInline = true;
          sso = {
            ssoService = config.my.jitsi-meet.domain;
            tokenService = "${config.my.authelia.domain}/api/oidc";
            clientId = "jitsi";
          };
        };
        interfaceConfig = {
          SHOW_JITSI_WATERMARK = false;
          SHOW_WATERMARK_FOR_GUESTS = false;
        };
      };

      # NGINX configuration
      nginx.virtualHosts."${config.my.jitsi-meet.domain}" = {
        enableACME = false;
        forceSSL = false;
        listen = [ { addr = "127.0.0.1"; port = 8090; } ];
      };

      # Prosody configuration
      prosody = {
        package = pkgs.prosody.override {
          withExtraLuaPackages = p: with p; [ cjson basexx luaossl inspect ];
        };
        virtualHosts."${config.my.jitsi-meet.domain}".extraConfig = ''
          app_id = "jitsi"
          allow_empty_token = false
          cache_keys_url = "https://${config.my.authelia.domain}/jwks.json"
          asap_accepted_issuers = { "https://${config.my.authelia.domain}" }
          asap_require_room_claim = false
        '';
      };

      # Firewall
      jitsi-videobridge.openFirewall = true;
    };

    # Traefik Proxy
    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        # Jitsi router
        routers.jitsi-meet = {
          service = "jitsi-meet";
          entrypoints = "websecure";
          rule = "Host(`${config.my.jitsi-meet.domain}`)";
        };

        # Jitsi service
        services.jitsi-meet.loadbalancer.servers = [
          { url = "http://localhost:8090"; }
        ];
      };
    };
  };
}