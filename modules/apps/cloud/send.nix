{
  flake.modules.nixos.send = { config, ... }: {
    # Authelia ForwardAuth
    services.authelia.instances.main.enable = true;

    # Send configuration
    services.send = {
      enable = true;
      baseUrl = "https://${config.my.send.domain}";
    };

    # Traefik Proxy
    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        # Send router
        routers = {
          send-upload = {
            service = "send";
            entryPoints = "websecure";
            priority = 100;
            rule = "Host(`${config.my.send.domain}`) && (Path(`/`) || Path(`/api/ws`) || PathPrefix(`/api/upload`))";
            middlewares = [ "authelia@file" ];
          };
          send = {
            service = "send";
            entryPoints = "websecure";
            priority = 10;
            rule = "Host(`${config.my.send.domain}`) && !Path(`/api/ws`) && !PathPrefix(`/api/upload`)";
          };
        };

        # Send service
        services.send.loadBalancer.servers = [
          { url = "http://127.0.0.1:${toString config.services.send.port}"; }
        ];
      };
    };
  };
}
