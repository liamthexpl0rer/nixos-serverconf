{
  flake.modules.nixos.traefik = { lib, config, ... }: {
    # Open required network ports
    networking.firewall.allowedTCPPorts = [ 80 443 ];

    # Create folder and file permissions
    systemd = {
      services.traefik = {
        preStart = ''
          touch ${config.services.traefik.dataDir}/acme.json
          chmod 600 ${config.services.traefik.dataDir}/acme.json
        '';
        serviceConfig = {
          ExecStartPre = lib.mkBefore [];
        };
      };
      tmpfiles.settings."traefik_folders" = {
        "/var/log/traefik" = {
          d.mode = "0755";
          d.user = "traefik";
          d.group = "traefik";
        };
        "/var/lib/traefik/dynamic" = {
          d.mode = "0755";
          d.user = "traefik";
          d.group = "traefik";
        };
      };
    };

    # Service
    services.traefik = {
      enable = true;
      group = lib.mkIf config.virtualisation.docker.enable "docker"; # Needed for docker backend

      # Static Configuration
      staticConfigOptions = {
        global = {
          sendAnonymousUsage = false;
        };
        log = {
          level = "INFO";
          filePath = "${config.services.traefik.dataDir}/traefik.log";
        };
        accessLog = {
          filePath = "/var/log/traefik/access.log";
        };

        # Plugins
        experimental.plugins = {
          crowdsec-bouncer = {
            moduleName = "github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin";
            version = "v1.6.0";
          };
          geoblock = {
            moduleName = "github.com/PascalMinder/geoblock";
            version = "v0.2.5";
          };
        };

        # Entrypoints
        entrypoints = {
          web = {
            address = ":80";
            asDefault = true;
            http = {
              redirections.entrypoint = {
                to = "websecure";
                scheme = "https";
              };
            };
          };
          websecure = {
            address = ":443";
            asDefault = true;
            http = {
              tls.certResolver = "letsencrypt";
              middlewares = [ "crowdsec@file" "default@file" ];
            };
          };
        };
        serversTransport = {
          insecureSkipVerify = true;
        };

        # Providers
        providers = {
          docker = lib.mkIf config.virtualisation.docker.enable {
            endpoint = "unix:///var/run/docker.sock";
            exposedByDefault = false;
          };
          # Override the NixOS module's single-file provider with a watched directory,
          # allowing runtime-written configs (e.g. crowdsec IPs) alongside nix-generated ones.
          file = {
            directory = "/var/lib/traefik/dynamic";
            watch = true;
          };
        };

        # Certificate resolvers
        certificatesResolvers.letsencrypt.acme = {
          email = config.my.mail.contact;
          storage = "${config.services.traefik.dataDir}/acme.json";
          caServer = "https://acme-v02.api.letsencrypt.org/directory";
          httpchallenge.entrypoint = "web";
        };
      };
    };
  };
}