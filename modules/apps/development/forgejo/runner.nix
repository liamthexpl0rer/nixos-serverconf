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
            "native:host"

            # Docker execution
            "node26:docker://node:26-bookworm"
          ];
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
