{
  flake.modules.nixos.gitea-runner = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      "git-runner/token" = { };
    };

    services.gitea-actions-runner.instances = {
      "l14m-codeberg-1" = {
        enable = true;
        url = ""; # URL must be extracted from _secrets.yaml
        token = "${config.sops.secrets."git-runner/token"}";
        labels = [
          "ubuntu-latest:docker://ubuntu:latest"
        ];
      };
    };
  };
}