{
  flake.modules.nixos.traefik = { pkgs, config, lib, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # Traefik configuration
        "traefik/tl_domain" = { };
        "crowdsec/bouncer-key-traefik" = { };
      };
      templates = {
        "docker-traefik/crowdsec.yaml".content = ''
          http:
            middlewares:
              crowdsec:
                plugin:
                  crowdsec-bouncer:
                    enabled: true
                    crowdseclapikey: "${config.sops.placeholder."crowdsec/bouncer-key-traefik"}"
                    forwardedHeadersCustomName: X-Real-Ip
                    forwardedHeadersTrustedIps:
                        - 109.224.228.0/23
                        - 109.224.230.0/23
                        - 38.92.173.0/24
                        - 91.200.176.0/24
                        - 103.180.114.0/24
                        - 103.180.115.0/24
                        - 107.150.176.0/24
                        - 109.104.146.0/24
                        - 109.104.147.0/24
                        - 157.53.226.0/24
                        - 2400:52e0:1::/48
                        - 2400:52e0:2::/48
                        - 2400:52e0:1500::/48
                        - 2400:52e0:1501::/48
                        - 2400:52e0:1502::/48
                        - 2400:52e0:1690::/48
                        - 2400:52e0:1a00::/48
                        - 2400:52e0:1a01::/48
                        - 2400:52e0:1a02::/48
                        - 2400:52e0:1a03::/48
        '';
        "docker-traefik/default.yaml".content = ''
          http:
            middlewares:
              default:
                chain:
                  middlewares:
                    - default-security-headers
                    - gzip
              default-security-headers:
                headers:
                  browserXssFilter: true
                  contentTypeNosniff: true
                  forceSTSHeader: true
                  frameDeny: true
                  stsIncludeSubdomains: true
                  stsPreload: true
                  stsSeconds: 31536000
                  customFrameOptionsValue: "SAMEORIGIN"
                  customResponseHeaders:
                    Referrer-Policy: "strict-origin-when-cross-origin"
                    Content-Security-Policy: "frame-ancestors 'self' https://*.${config.sops.placeholder."traefik/tl_domain"};"
                    Permissions-Policy: "geolocation=(), microphone=(), camera=()"
              gzip:
                compress: {}
        '';
      };
    };

    # Runtime
    virtualisation.docker = {
      enable = true;
      autoPrune.enable = true;
    };
    virtualisation.oci-containers.backend = "docker";

    # Configuration files
    environment.etc."docker-traefik" = {
      enable = true;
      source = ./_dotfiles;
    };

    # Containers
    virtualisation.oci-containers.containers."traefik" = {
      image = "traefik";
      environment = {
        "TZ" = "Europe/Berlin";
      };
      volumes = [
        "/opt/docker/traefik/certs:/certs:rw"
        "/etc/docker-traefik/traefik.yaml:/traefik.yaml:ro"

        "/etc/docker-traefik/conf/authentik.yaml:/conf/authentik.yaml:ro"
        "/etc/docker-traefik/conf/geoblock.yaml:/conf/geoblock.yaml:ro"
        "${config.sops.templates."docker-traefik/default.yaml".path}:/conf/default.yaml:ro"
        "${config.sops.templates."docker-traefik/crowdsec.yaml".path}:/conf/crowdsec.yaml:ro"

        "/var/log/traefik:/var/log/traefik:rw"
        "/var/run/docker.sock:/var/run/docker.sock:ro"
      ];
      ports = [
        "80:80/tcp"
        "443:443/tcp"
      ];
      networks = [
        "frontend"
      ];
      log-driver = "journald";
    };
    systemd.services."docker-traefik" = {
      serviceConfig = {
        Restart = lib.mkOverride 90 "always";
        RestartMaxDelaySec = lib.mkOverride 90 "1m";
        RestartSec = lib.mkOverride 90 "100ms";
        RestartSteps = lib.mkOverride 90 9;
      };
      after = [
        "docker-network-frontend.service"
      ];
      requires = [
        "docker-network-frontend.service"
      ];
      partOf = [
        "docker-compose-traefik-root.target"
      ];
      wantedBy = [
        "docker-compose-traefik-root.target"
      ];
    };

    # Networks
    systemd.services."docker-network-frontend" = {
      path = [ pkgs.docker ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStop = "docker network rm -f frontend";
      };
      script = ''
        docker network inspect frontend || docker network create frontend
      '';
      partOf = [ "docker-compose-traefik-root.target" ];
      wantedBy = [ "docker-compose-traefik-root.target" ];
    };

    # Root service
    # When started, this will automatically create all resources and start
    # the containers. When stopped, this will teardown all resources.
    systemd.targets."docker-compose-traefik-root" = {
      unitConfig = {
        Description = "Root target generated by compose2nix.";
      };
      wantedBy = [ "multi-user.target" ];
    };
  };
}
