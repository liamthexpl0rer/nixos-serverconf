{ config, pkgs, ... }: {

  flake.modules.nixos."hosts/l14m-server-2" = { pkgs, ... }: {
    imports = [
      # Include the results of the hardware scan.
      ./_hardware-configuration.nix
    ] ++ (with config.flake.modules.nixos; [
        base

        # --- Users ---
        l14m

        # --- Maintenance services ---
        vm-guest

        duplicati
        traefik
        #crowdsec

        # --- Core services ---
        authentik
        headscale
        synapse

        # --- Optional services ---
        #gitea-runner
        vaultwarden
        linkstack
        #minecraft
        #mumble

        # --- NAC services ---
        #nextcloud
        #owncast
    ]);

    # Disable firewall (ensure that you're using an network firewall!)
    networking.firewall.enable = false;

    # Variables
    my = {
      domain = "test.liamthexpl0rer.de";

      # Global mail variables
      mail = {
        contact = "noreply@liamthexpl0rer.de";

        # SMTP variables
        smtp = {
          from_address = "noreply";
          from_domain = "liamthexpl0rer.de";
          host = "smtp.lettermint.co";
          port = 587;
        };
      };

      # Nextcloud variables
      nextcloud.domain = "nak-cloud.test.liamthexpl0rer.de";
      onlyoffice.domain = "nak-office.test.liamthexpl0rer.de";

      # Owncast variables
      owncast.domain = "nak-live.test.liamthexpl0rer.de";

      # Headscale variables
      headscale.oidc = {
        issuer = "";
        client_id = "";
      };

      # Headplane variables
      headplane.oidc = {
        issuer = "";
        client_id = "";
      };

      # Synapse variables
      synapse.oidc = {
        issuer = "";
        client_id = "";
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
