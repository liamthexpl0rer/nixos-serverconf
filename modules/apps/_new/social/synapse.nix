{
  # Work in progress...
  flake.modules.nixos.synapse = {
    services.matrix-synapse = {
      enable = true;
      dataDir = "/opt/apps/matrix-synapse";

      # Configuration
      settings = {
        # File paths
        media_store_path = "/opt/apps/matrix-synapse/media_store";
        signing_key_path = "/opt/apps/matrix-synapse/homeserver.signing.key";

        # Database
        database = {
          name = "psycopg2";
          args = {
            user = "synapse";
            database = "synapse";
          };
        };
      };
    };
  };
}