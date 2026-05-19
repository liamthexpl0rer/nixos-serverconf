{
  flake.modules.nixos.base = { config, pkgs, ... }: {
    # SOPS secrets
    sops.secrets = {
      "postgres/password" = { };
    };

    # Configuration
    services.postgresql = {
      dataDir = "/opt/apps/postgresql/";
      initialScript = pkgs.writeText "init-sql-script" ''
        alter user postgres with password '${config.sops.placeholder."postgres/password"}';
      '';
    };

    # Create folder
    systemd.tmpfiles.settings."postgresql_folders" = {
      "${config.services.postgresql.dataDir}" = {d.mode = "0700"; d.user = "postgres"; d.group = "postgres"; };
    };

    # Backups
    services.postgresqlBackup = {
      enable = true;
      location = "/opt/backup/postgresql";
      backupAll = true;
    };
  };
}