{
  flake.modules.nixos.radicle-seed =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      radicleConfigFile = lib.pipe config.systemd.services.radicle-node.serviceConfig.BindReadOnlyPaths [
        lib.toList
        (map (b: lib.head (lib.splitString ":" b)))
        (lib.filter (lib.hasSuffix "config.json"))
        lib.head
      ];
      radicle-explorer = pkgs.radicle-explorer.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          cat > config/local.json <<'EOF'
          {
            "preferredSeeds": [
              {
                "hostname": "rad.liamthexpl0rer.de",
                "port": 443,
                "scheme": "https"
              }
            ]
          }
          EOF
        '';
      });
    in
    {
      # SOPS secrets
      sops.secrets = {
        "radicle/privatekey" = {
          owner = "radicle";
          group = "radicle";
          mode = "0400";
          path = "/var/lib/radicle/keys/radicle";
        };
        "meilisearch/masterKey" = { };
      };

      # Install radicle-cli
      environment.systemPackages = [ pkgs.radicle-node ];
      nixpkgs.config.permittedInsecurePackages = [ "radicle-node-1.10.3" ];

      # Place the publicKey and configFile in the right folder
      systemd.tmpfiles.rules = [
        "C+ /var/lib/radicle/config.json 0644 radicle radicle - ${radicleConfigFile}"
        "C+ /var/lib/radicle/keys/radicle.pub 0644 radicle radicle - ${
          pkgs.writeText "radicle.pub" (config.services.radicle.publicKey + "\n")
        }"
      ];

      # Radicle seed configuration
      services.radicle = {
        enable = true;
        privateKey = config.sops.secrets."radicle/privatekey".path;
        publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPpRkypxnxBVuiDl10q9uKfaZUT+u+UFxNK2BE3wLtZm ${config.my.radicle.domains.p2p}";
        node = {
          listenPort = 8776;
          openFirewall = true;
        };
        settings = {
          node = {
            alias = config.my.radicle.domains.p2p;
            externalAddresses = [
              "${config.my.radicle.domains.p2p}:${toString config.services.radicle.node.listenPort}"
            ];
            seedingPolicy.default = "block";
          };
          web = {
            description = "Welcome to my radicle node! \nhttps://me.liamthexpl0rer.de";
            avatarUrl = "https://me.liamthexpl0rer.de/assets/img/1_1758030489.jpg";
            bannerUrl = "https://me.liamthexpl0rer.de/assets/img/background-img/1_1758032860.png";
          };
        };
        httpd = {
          enable = true;
          listenPort = 8999;
        };
      };

      # Radicle Explorer
      services.nginx = {
        enable = true;
        virtualHosts.radicle-explorer = {
          listen = [
            {
              addr = "127.0.0.1";
              port = 8081;
            }
          ];
          root = "${radicle-explorer}";
          locations."/".tryFiles = "$uri $uri/ /index.html";
        };
      };

      # Configure radicle-search
      services.meilisearch = {
        enable = true;
        masterKeyFile = config.sops.secrets."meilisearch/masterKey".path;
      };
      systemd.services = {
        radicle-httpd = {
          environment = {
            RADICLE_SEARCH_URL = "http://localhost:${toString config.services.meilisearch.listenPort}";
            RADICLE_SEARCH_INDEX_NAME = "repos";
            RADICLE_SEARCH_TIMEOUT_MS = "500";
          };
          serviceConfig = {
            LoadCredential = [ "meilikey:${config.sops.secrets."meilisearch/masterKey".path}" ];
            ExecStart = lib.mkForce "${pkgs.writeShellScript "radicle-httpd-start" ''
              set -euo pipefail
              export RADICLE_SEARCH_KEY="$(cat "$CREDENTIALS_DIRECTORY/meilikey")"
              exec ${pkgs.radicle-httpd}/bin/radicle-httpd --listen 127.0.0.1:${toString config.services.radicle.httpd.listenPort}
            ''}";
          };
        };
        radicle-search = {
          after = [
            "radicle-node.service"
            "meilisearch.service"
          ];
          wants = [ "meilisearch.service" ];
          requires = [ "radicle-node.service" ];
          wantedBy = [ "multi-user.target" ];
          environment = {
            RAD_HOME = "/var/lib/radicle";
            RADICLE_SEARCH_MEILI_URL = "http://localhost:${toString config.services.meilisearch.listenPort}";
            RUST_LOG = "info";
          };
          script = ''
            export RADICLE_SEARCH_MEILI_KEY="$(cat "$CREDENTIALS_DIRECTORY/meilikey")"
            exec ${pkgs.radicle-httpd}/bin/radicle-search
          '';
          serviceConfig = {
            User = "radicle";
            Group = "radicle";
            Restart = "on-failure";
            RestartSec = 10;
            LoadCredential = [ "meilikey:${config.sops.secrets."meilisearch/masterKey".path}" ];
          };
        };
      };

      # Traefik Proxy
      services.traefik = {
        enable = true;
        dynamicConfigOptions.http = {
          routers = {
            radicle-api = {
              service = "radicle-api";
              entrypoints = [ "websecure" ];
              rule = "Host(`${config.my.radicle.domains.web}`) && (PathPrefix(`/api`) || PathPrefix(`/raw`) || PathRegexp(`^/[^/]+\\.git(/|$)`))";
              priority = 100;
            };
            radicle-explorer = {
              service = "radicle-explorer";
              entrypoints = [ "websecure" ];
              rule = "Host(`${config.my.radicle.domains.web}`)";
              priority = 10;
            };
          };
          services = {
            radicle-api.loadbalancer.servers = [
              { url = "http://localhost:${toString config.services.radicle.httpd.listenPort}"; }
            ];
            radicle-explorer.loadbalancer.servers = [ { url = "http://localhost:8081"; } ];
          };
        };
      };
    };
}
