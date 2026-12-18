outer@{ config, pkgs, ... }: {

  flake.modules.nixos."hosts/l14m-raspi-1" = { lib, pkgs, config, ... }: {
    imports = [
      # Include the results of the hardware scan.
      ./_hardware-configuration.nix
    ]
    ++ (with outer.config.flake.modules.nixos; [
      # --- Users ---
      l14m

      # --- Core services ---
      alloy

      # --- Optional services ---
      # emby
      forgejo
      # immich
      nextcloud
      uptime-kuma
      vaultwarden
    ]);

    # Service configuration
    my = {
      # SLD and subdomains
      domain = "l14mx.de";
      forgejo.domain = "git.l14mx.de";
      uptime-kuma.domain = "status.l14mx.de";

      # Global mail variables
      mail = {
        contact = "liamthexpl0rer@l14mx.de";

        # SMTP variables
        smtp = {
          from_address = "noreply";
          from_domain = "liamthexpl0rer.de";
          host = "mxf92c.netcup.net";
          port = 465;
        };
      };
    };

    # Disable browsable documentation
    documentation.nixos.enable = false;

    # Mount NFS share into Nextcloud (if used)
    my.nextcloud.dataDir = "/mnt/unraid/nextcloud";
    fileSystems."/mnt/unraid/nextcloud" =
      lib.mkIf (config.virtualisation.oci-containers.containers ? "nextcloud-server")
        {
          device = "unraid.home.arpa:/mnt/user/appfiles/nextcloud";
          fsType = "nfs";
          options = [
            "rw"
            "nfsvers=3"
            "hard"
            "timeo=600"
            "_netdev"
            "x-systemd.automount"
            "x-systemd.idle-timeout=600"
          ];
        };

    # Network configuration
    networking = {
      # DNS Servers
      nameservers = [
        "10.0.20.1"
        "fdfc:c648:4940:14::1"
      ];

      # Static IPs
      interfaces.end0 = {
        ipv6.addresses = [
          {
            address = "fdfc:c648:4940:14::13";
            prefixLength = 64;
          }
        ];
        ipv4.addresses = [
          {
            address = "10.0.20.13";
            prefixLength = 24;
          }
        ];
      };

      # Default Gateways
      defaultGateway = {
        address = "10.0.20.1";
        interface = "end0";
      };
      defaultGateway6 = {
        address = "fdfc:c648:4940:14::1";
        interface = "end0";
      };
    };

    # Automatic system upgrades
    system.autoUpgrade = {
      enable = true;
      flake = "git+https://codeberg.org/liamthexpl0rer/nixos-serverconf?ref=main";
      flags = [
        "--print-build-logs"
      ];
      dates = "02:45";
      randomizedDelaySec = "45min";
      allowReboot = true;
      rebootWindow = {
        lower = "03:00";
        upper = "05:00";
      };
    };

    # Enable Hardware acceleration
    hardware.graphics.enable = true;

    # This value determines the NixOS release from which the default
    # settings for stateful data, like file locations and database versions
    # on your system were taken. It‘s perfectly fine and recommended to leave
    # this value at the release version of the first install of this system.
    # Before changing this value read the documentation for this option
    # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
    system.stateVersion = "26.11"; # Did you read the comment?
  };
}
