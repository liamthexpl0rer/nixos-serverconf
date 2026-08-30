{
  flake.modules.nixos.radicle-seed = { config, pkgs, ... }: {
    # SOPS secrets
    sops.secrets = {
      "radicle/privatekey" = { };
    };

    services.radicle = {
      enable = true;

      privateKey = config.sops.secrets."radicle/privatekey".path;
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPpRkypxnxBVuiDl10q9uKfaZUT+u+UFxNK2BE3wLtZm ${config.my.radicle.domains.p2p}";

      node = {
        listenPort = 8776;
        openFirewall = true;
      };

      settings.node = {
        alias = config.my.radicle.domains.p2p;
        externalAddresses = [
          "${config.my.radicle.domains.p2p}:${toString config.services.radicle.node.listenPort}"
        ];
        seedingPolicy = {
          default = "block";
        };
      };

      httpd = {
        enable = true;
        listenPort = 8999;
      };
    };

    # Radicle Explorer
    environment.systemPackages = [ pkgs.radicle-explorer ];
    services.nginx = {
      enable = true;
      virtualHosts.radicle-explorer = {
        listen = [
          {
            addr = "127.0.0.1";
            port = 8081;
          }
        ];
        root = "${pkgs.radicle-explorer}";
        locations."/".tryFiles = "$uri $uri/ /index.html";
      };
    };

    # Traefik Proxy
    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        routers = {
          radicle-api = {
            service = "radicle-api";
            entrypoints = [ "websecure-8448" ];
            rule = "Host(`${config.my.radicle.domains.web}`) && (PathPrefix(`/api`)";
          };
          radicle-explorer = {
            service = "radicle-explorer";
            entrypoints = [ "websecure" ];
            rule = "Host(`${config.my.radicle.domains.web}`)";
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
