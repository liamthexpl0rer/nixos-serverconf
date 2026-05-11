{
  flake.modules.nixos.postgres = { config, pkgs, ... }: {
    # SOPS secrets
    sops.secrets = {
      "postgres/password" = { };
    };

    # Configuration
    services.postgresql = {
      enable = true;
      dataDir = "/opt/apps/postgresql/${config.services.postgresql.package.psqlSchema}";
      initialScript = pkgs.writeText "init-sql-script" ''
        alter user postgres with password '${config.sops.placeholder."postgres/password"}';
      '';
    };

    # Backups
    services.postgresqlBackup = {
      enable = true;
      location = "/opt/backup/postgresql";
    };
  };
}