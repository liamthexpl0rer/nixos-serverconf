{
  flake.modules.nixos.deps =
    {
      lib,
      config,
      pkgs,
      ...
    }:
    {
      # SOPS secrets
      sops = {
        secrets = {
          "acme/dns/bunny-key" = { };
          "acme/p-actalis/kid" = { };
          "acme/p-actalis/hmac" = { };
        };
        templates."traefik.env".content = ''
          BUNNY_API_KEY=${config.sops.placeholder."acme/dns/bunny-key"}
          BUNNY_POLLING_INTERVAL=15
          BUNNY_PROPAGATION_TIMEOUT=600
          ACME_ACTALIS_KID=${config.sops.placeholder."acme/p-actalis/kid"}
          ACME_ACTALIS_HMAC=${config.sops.placeholder."acme/p-actalis/hmac"}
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

      # Logrotate
      services.logrotate = {
        enable = true;
        settings."/var/log/traefik/access.log" = {
          frequency = "monthly";
          rotate = 0;
          copytruncate = true;
        };
      };

      # Service
      services.traefik = {
        enable = true;
        group = lib.mkIf config.virtualisation.docker.enable "docker"; # Needed for docker backend

        # Static Configuration
        staticConfigOptions = {
          global.sendAnonymousUsage = false;
          log.level = "INFO";
          accessLog.filePath = "/var/log/traefik/access.log";

          # API & Dashboard
          api = {
            dashboard = false;
            insecure = true;
          };

          # Metrics
          metrics.prometheus = { };

          # Plugins
          experimental.plugins.crowdsec-bouncer = {
            moduleName = "github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin";
            version = "v1.6.0";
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
                  "default@file"
                ]
                ++ lib.optionals config.services.crowdsec.enable [
                  "crowdsec@file"
                ];
              };
              forwardedHeaders.trustedIPs = [ "$BUNNY_TRUSTED_IPS" ];
            };
            websecure-8443 = {
              address = ":8443";
              http = {
                tls.certResolver = "actalis";
                middlewares = [
                  "default@file"
                ]
                ++ lib.optionals config.services.crowdsec.enable [
                  "crowdsec@file"
                ];
              };
              forwardedHeaders.trustedIPs = [ "$BUNNY_TRUSTED_IPS" ];
            };
          };
          serversTransport.insecureSkipVerify = true;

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

        # Enforce secure algorithms
        dynamicConfigOptions = {
          tls.options.default = {
            minVersion = "VersionTLS13";
            curvePreferences = [
              "X25519MLKEM768"
              "SecP256r1MLKEM768"
              "SecP384r1MLKEM1024"
            ];
          };
        };

        environmentFiles = [
          "/var/lib/bunny-ips/traefik.env"
          config.sops.templates."traefik.env".path
        ];
      };
    };
}
