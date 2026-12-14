{
  flake.modules.nixos.synapse = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      "synapse/secret/draupnir_accesstoken" = { };
    };

    services.draupnir = {
      enable = true;
      secrets.accessToken = config.sops.secrets."synapse/secret/draupnir_accesstoken".path;

      settings = {
        homeserverUrl = "http://localhost:8008";
        managementRoom = "#moderation:${config.my.synapse.server_name}";

        noop = false;
        autojoinOnlyIfManager = true;
        roomStateBackingStore.enabled = true;
        displayReports = true;
        automaticallyRedactForReasons = [
          "spam"
          "advertising"
        ];
        commands = {
          symbolPrefixes = [
            "/"
          ];
          ban.defaultReasons = [
            "spam"
            "harassment"
          ];
        };

        web = {
          enabled = true;
          port = "7888";
          address = "localhost";
          abuseReporting.enabled = true;
        };
      };
    };

    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        middlewares.draupnir.replacePathRegex = {
          regex = "^/_matrix/client/(r0|v3)/rooms/([^/]*)/report/(.*)$";
          replacement = "/api/1/report/$2/$3";
        };
        routers.draupnir = {
          rule = "Host(`${config.my.synapse.domain}`) && PathRegexp(`^/_matrix/client/(r0|v3)/rooms/[^/]*/report/`)";
          entryPoints = [ "websecure" ];
          middlewares = [ "draupnir" ];
          service = "draupnir";
          priority = 1000;
        };
        services.draupnir.loadbalancer.servers = [
          { url = "http://localhost:${config.services.draupnir.settings.web.port}"; }
        ];
      };
    };
  };
}
