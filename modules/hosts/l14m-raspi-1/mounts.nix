{
  flake.modules.nixos."hosts/l14m-raspi-1" = { lib, config, ... }: {
    # Mount NFS shares
    my = {
      nextcloud.dataDir = "/mnt/unraid/nextcloud";
      emby.dataDir = "/mnt/unraid/emby";
    };

    fileSystems = {
      "${config.my.nextcloud.dataDir}" = lib.mkIf (config.virtualisation.oci-containers.containers ? "nextcloud-server") {
        device = "unraid.home.arpa:/mnt/user/appfiles/nextcloud";
        fsType = "nfs";
        options = [
          "rw"
          "hard"
          "timeo=600"
          "_netdev"
          "x-systemd.automount"
          "x-systemd.idle-timeout=600"
        ];
      };
      "${config.my.emby.dataDir}" = lib.mkIf (config.virtualisation.oci-containers.containers ? "emby-server") {
        device = "unraid.home.arpa:/mnt/user/media";
        fsType = "nfs";
        options = [
          "ro"
          "hard"
          "timeo=600"
          "_netdev"
          "x-systemd.automount"
          "x-systemd.idle-timeout=600"
        ];
      };
    };   
  };
}