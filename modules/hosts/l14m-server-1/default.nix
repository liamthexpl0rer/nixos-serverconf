{ config, pkgs, ... }: {

  flake.modules.nixos."hosts/l14m-server-1" = { lib, pkgs, ... }: {
    imports = [
      # Include the results of the hardware scan.
      ./_hardware-configuration.nix
    ]
    ++ (with config.flake.modules.nixos; [
      # --- Users ---
      l14m

      # --- Core services ---
      vm-guest
      duplicati
      crowdsec
      monitoring
      alloy

      # --- Optional services ---
      firewall-bunny
      vaultwarden
      headscale
      murmur
      radicle-seed
      send
      synapse
      linkstack
      nextcloud
    ]);

    # Service configuration
    my = {
      # SLD and subdomains
      domain = "liamthexpl0rer.de";
      domain2 = "l14mx.de";
      synapse.server_name = "l14mx.de";
      synapse.domain = "chat.l14mx.de";
      linkstack.domain = "me.liamthexpl0rer.de";
      send.domain = "send.l14mx.de";
      nextcloud.domain = "nak-cloud.l14mx.de";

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

    # nixpkgs override
    nixpkgs.config.permittedInsecurePackages = [
      "radicle-node-1.10.3"
    ];

    # Disable browsable documentation
    documentation.nixos.enable = false;

    # Network configuration
    networking = {
      # DNS Servers
      nameservers = [
        "46.38.225.230"
        "46.38.252.230"
        "2a03:4000:0:1::e1e6"
        "2a03:4000:8000::fce6"
      ];

      # Static IPs
      interfaces.ens3 = {
        ipv6.addresses = [
          {
            address = "2a03:4000:2:c1d::10";
            prefixLength = 64;
          }
        ];
        ipv4.addresses = [
          {
            address = "46.38.237.119";
            prefixLength = 21;
          }
        ];
      };

      # Default Gateways
      defaultGateway = {
        address = "46.38.232.1";
        interface = "ens3";
      };
      defaultGateway6 = {
        address = "fe80::1";
        interface = "ens3";
      };
    };

    # Don't accept RAs
    boot.kernel.sysctl = {
      "net.ipv6.conf.ens3.accept_ra" = 0;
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

    # This value determines the NixOS release from which the default
    # settings for stateful data, like file locations and database versions
    # on your system were taken. It‘s perfectly fine and recommended to leave
    # this value at the release version of the first install of this system.
    # Before changing this value read the documentation for this option
    # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
    system.stateVersion = "25.11"; # Did you read the comment?
  };
}
