{
  flake.modules.nixos.alloy = { config, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        "monitoring/loki/password" = { };
        "monitoring/prometheus/password" = { };
      };
      templates."alloy.env".content = ''
        loki_url=https://loki.liamthexpl0rer.de/loki/api/v1/push
        loki_username=loki
        loki_password=${config.sops.placeholder."monitoring/loki/password"}
        prometheus_url=https://prometheus.liamthexpl0rer.de/api/v1/write
        prometheus_username=prometheus
        prometheus_password=${config.sops.placeholder."monitoring/prometheus/password"}
      '';
    };

    services.alloy = {
      enable = true;
      configPath = ./_config.alloy;
      environmentFile = config.sops.templates."alloy.env".path;
    };
  };
}
