{
  flake.modules.nixos.gitea-runner = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      "git-runner/token" = { };
    };

    services.gitea-actions-runner.instances = {
      "l14m-codeberg-1" = {
        enable = true;
        name = config.networking.hostName;
        url = "https://codeberg.org";
        tokenFile = "${config.sops.secrets."git-runner/token".path}";
        labels = [
          "ubuntu-latest:docker://ubuntu:latest"
        ];
      };
    };
  };
}