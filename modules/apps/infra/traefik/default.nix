{
  flake.modules.nixos.traefik = { lib, config, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        "traefik/dns/bunny-key" = { };
        "traefik/acme-actalis/kid" = { };
        "traefik/acme-actalis/hmac" = { };
      };
      templates."traefik.env".content = ''
        BUNNY_API_KEY=${config.sops.placeholder."traefik/dns/bunny-key"}
        BUNNY_POLLING_INTERVAL=15
        BUNNY_PROPAGATION_TIMEOUT=600
        ACME_ACTALIS_KID=${config.sops.placeholder."traefik/acme-actalis/kid"}
        ACME_ACTALIS_HMAC=${config.sops.placeholder."traefik/acme-actalis/hmac"}
      '';
    };

    # Open required network ports
    networking.firewall.allowedTCPPorts = [
      80
      443
      8443
    ];

    # Create folder and file permissions
    systemd = {
      services.traefik = {
        preStart = ''
          touch ${config.services.traefik.dataDir}/acme.json
          chmod 600 ${config.services.traefik.dataDir}/acme.json
        '';
        serviceConfig = {
          ExecStartPre = lib.mkBefore [ ];
        };
      };
      tmpfiles.settings."traefik_folders" = {
        "/var/log/traefik" = {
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
            forwardedHeaders.trustedIPs = [ "$BUNNY_TRUSTED_IPS" ];
          };
          websecure = {
            address = ":443";
            asDefault = true;
            http = {
              tls.certResolver = "actalis";
              middlewares = [
                "crowdsec@file"
                "default@file"
              ];
            };
            forwardedHeaders.trustedIPs = [ "$BUNNY_TRUSTED_IPS" ];
          };
          websecure-8443 = {
            address = ":8443";
            http = {
              tls.certResolver = "actalis";
              middlewares = [
                "crowdsec@file"
                "default@file"
              ];
            };
            forwardedHeaders.trustedIPs = [ "$BUNNY_TRUSTED_IPS" ];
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
        };

        # Certificate resolvers
        certificatesResolvers = {
          letsencrypt.acme = {
            email = config.my.mail.contact;
            storage = "${config.services.traefik.dataDir}/acme.json";
            caServer = "https://acme-v02.api.letsencrypt.org/directory";
            dnschallenge.provider = "bunny";
          };
          actalis.acme = {
            email = config.my.mail.contact;
            storage = "${config.services.traefik.dataDir}/acme-actalis.json";
            caServer = "https://acme-api.actalis.com/acme/directory";
            dnschallenge.provider = "bunny";
            eab = {
              kid = "\${ACME_ACTALIS_KID}";
              hmacEncoded = "\${ACME_ACTALIS_HMAC}";
            };
          };
        };
      };
      environmentFiles = [
        "/var/lib/bunny-ips/traefik.env"
        config.sops.templates."traefik.env".path
      ];
    };
  };
}
