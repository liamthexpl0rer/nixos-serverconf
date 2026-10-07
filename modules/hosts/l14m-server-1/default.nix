{ config, pkgs, ... }: {

  flake.modules.nixos."hosts/l14m-server-1" = { pkgs, ... }: {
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
      dockhand
      crowdsec

      # --- Optional services ---
      firewall-bunny
      vaultwarden
      headscale
      murmur
      radicle-seed
      send
      synapse
      jitsi-meet
      #gitea-runner

      # --- NAK services ---
      nextcloud
    ]);

    # Service configuration
    my = {
      # SLD and subdomains
      domain = "liamthexpl0rer.de";
      domain2 = "l14mx.de";
      synapse.server_name = "l14mx.de";
      synapse.domain = "chat.l14mx.de";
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
      "jitsi-meet-1.0.8792"
    ];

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

    # This value determines the NixOS release from which the default
    # settings for stateful data, like file locations and database versions
    # on your system were taken. It‘s perfectly fine and recommended to leave
    # this value at the release version of the first install of this system.
    # Before changing this value read the documentation for this option
    # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
    system.stateVersion = "25.11"; # Did you read the comment?
  };
}
