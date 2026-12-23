{
  flake.modules.nixos."hosts/l14m-raspi-1" = { config, ... }: {
    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        routers.homeassistant = {
          rule = "Host(`home.${config.my.domain}`)";
          entryPoints = [ "websecure" ];
          service = "homeassistant";
        };
        services.homeassistant.loadBalancer.servers = [
          { url = "https://hass.home.arpa:443"; }
        ];
      };
    };
  };
}