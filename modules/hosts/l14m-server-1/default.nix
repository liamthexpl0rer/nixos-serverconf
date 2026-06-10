{ config, pkgs, ... }: {

  flake.modules.nixos."hosts/l14m-server-1" = { pkgs, ... }: {
    imports = [
      # Include the results of the hardware scan.
      ./_hardware-configuration.nix
    ] ++ (with config.flake.modules.nixos; [
        base

        # --- Users ---
        l14m

        # --- Core services ---
        vm-guest
        duplicati
        dockhand
        crowdsec
        traefik

        # --- Optional services ---
        authentik
        vaultwarden
        headscale
        synapse
        #gitea-runner
        linkstack
        minecraft

        # --- NAK services ---
        nextcloud
        owncast
    ]);

    # Service configuration
    my = {
      # SLD and subdomains
      domain = "liamthexpl0rer.de";
      synapse.server_name = "l14mx.de";
      synapse.domain = "chat.l14mx.de";
      linkstack.domain = "me.liamthexpl0rer.de";
      nextcloud.domain = "nak-cloud.l14mx.de";
      onlyoffice.domain = "nak-office.l14mx.de";
      owncast.domain = "nak-live.l14mx.de";


      # Global mail variables
      mail = {
        contact = "liamthexpl0rer@l14mx.de";

        # SMTP variables
        smtp = {
          from_address = "noreply";
          from_domain = "liamthexpl0rer.de";
          host = "smtp.lettermint.co";
          port = 587;
        };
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