{
  flake.modules.nixos.monitoring = { config, ... }: {
    # SOPS secrets
    sops.secrets."monitoring/loki/credentials" = {
      owner = "traefik";
    };

    services.loki = {
      enable = true;
      configuration = {
        auth_enabled = false;
        server.http_listen_port = 3100;

        common = {
          path_prefix = "/var/lib/loki";
          storage.filesystem = {
            chunks_directory = "/var/lib/loki/chunks";
            rules_directory = "/var/lib/loki/rules";
          };
          replication_factor = 1;
          ring.kvstore.store = "inmemory";
        };

        ingester = {
          chunk_idle_period = "1h";
          max_chunk_age = "1h";
          chunk_target_size = 1048576;
          chunk_retain_period = "30s";
        };

        compactor = {
          working_directory = "/var/lib/loki/compactor";
          retention_enabled = true;
          delete_request_store = "filesystem";
        };

        schema_config.configs = [
          {
            from = "2026-10-11";
            store = "tsdb";
            object_store = "filesystem";
            schema = "v13";
            index = {
              prefix = "index_";
              period = "24h";
            };
          }
        ];

        storage_config = {
          tsdb_shipper = {
            active_index_directory = "/var/lib/loki/tsdb-index";
            cache_location = "/var/lib/loki/tsdb-cache";
          };
          filesystem.directory = "/var/lib/loki/chunks";
        };

        limits_config = {
          reject_old_samples = true;
          reject_old_samples_max_age = "168h";
          retention_period = "30d";
        };
        ruler.alertmanager_url = "http://127.0.0.1:9093";
      };
    };

    # Traefik Proxy
    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        routers.loki = {
          service = "loki";
          entrypoints = [ "websecure" ];
          middlewares = [ "loki-auth@file" ];
          rule = "Host(`${config.my.loki.domain}`)";
        };

        services.loki.loadbalancer.servers = [
          { url = "http://127.0.0.1:${toString config.services.loki.configuration.server.http_listen_port}"; }
        ];

        middlewares.loki-auth.basicAuth.usersFile = config.sops.secrets."monitoring/loki/credentials".path;
      };
    };
  };
}
