{
  flake.modules.nixos.base =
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
          "postgres/password" = lib.mkIf config.services.postgresql.enable { };
        };
        templates."postgres.sh" = lib.mkIf config.services.postgresql.enable {
          owner = "postgres";
          content = ''
            alter user postgres with password '${config.sops.placeholder."postgres/password"}';
          '';
        };
      };

      # Configuration
      services.postgresql = {
        package = pkgs.postgresql_18;
        initialScript = config.sops.templates."postgres.sh".path;
      };

      # Backups
      services.postgresqlBackup = {
        enable = config.services.postgresql.enable;
        location = "/opt/backup/postgresql";
        backupAll = true;
      };
    };
}
