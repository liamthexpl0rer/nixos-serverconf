{
  flake.modules.nixos.minecraft = { pkgs, ... }: {
    services.minecraft-server = {
      enable = true;
      eula = true;
      dataDir = "/opt/apps/minecraft/data";
      package = pkgs.minecraftServers.vanilla-1-21;
      jvmOpts = "-Xmx4G -Xms12G";
    };
  };
}