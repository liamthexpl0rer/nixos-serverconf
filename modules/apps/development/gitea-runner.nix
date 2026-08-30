{
  flake.modules.nixos.gitea-runner = { config, ... }: {
    # SOPS secrets
    sops = {
      secrets."git-runner/token" = { };
      templates."git-runner.env".content = ''
        TOKEN=${config.sops.placeholder."git-runner/token"}
      '';
    };

    # Docker Runtime
    virtualisation.docker = {
      enable = true;
      autoPrune.enable = true;
    };
    virtualisation.oci-containers.backend = "docker";

    services.gitea-actions-runner.instances = {
      "l14m-codeberg-1" = {
        enable = true;
        name = config.networking.hostName;
        url = "https://codeberg.org";
        tokenFile = config.sops.templates."git-runner.env".path;
        labels = [
          "ubuntu-latest:docker://ubuntu:latest"
        ];
      };
    };
  };
}
