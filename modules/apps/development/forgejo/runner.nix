{
  flake.modules.nixos.forgejo = { config, pkgs, ... }: {
    # Secrets
    sops.secrets = {
      "forgejo/runner/secret" = { };
    };

    virtualisation.docker.enable = true;

    services.forgejo-runner = {
      instances.default = {
        enable = true;
        settings = {
          server.connections.forgejo = {
            url = "http://localhost:${toString config.services.forgejo.settings.server.HTTP_PORT}";
            uuid = "61303266-3762-6137-3866-663039373638";
            token_url = "file:///run/credentials/forgejo-runner-default.service/runner-secret";
          };
          runner.labels = [
            # Native execution on the host
            "nix-native:host"

            # Docker execution
            "nix-docker:docker://nixos/nix@sha256:c6d705b3a31501522d4492c4c136d785618a593ea0f30a6be1cbf3e5d8e0fc90"
            "node26:docker://node:26-bookworm"
          ];
          container = {
            options = ''
              -v /nix:/nix
              --memory=2g
              --memory-swap=2g
              --cpus=1
            '';
            valid_volumes = [
              "/nix"
            ];
          };
        };
      };
    };

    systemd.services.forgejo-runner-default = {
      path = [ pkgs.nix ];
      serviceConfig.LoadCredential = [
        "runner-secret:${config.sops.secrets."forgejo/runner/secret".path}"
      ];
    };
  };
}
