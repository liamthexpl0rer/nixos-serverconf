{
  flake.modules.nixos.podman = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [ podman-compose ];

    virtualisation = {
      containers.enable = true;
      podman = {
        enable = true;
        dockerCompat = true;
        defaultNetwork.settings.dns_enabled = true; # Required for containers under podman-compose to be able to talk to each other.
      };
    };
  };
}
