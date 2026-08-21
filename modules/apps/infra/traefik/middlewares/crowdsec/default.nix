{
  flake.modules.nixos.traefik = { lib, config, ... }: {
    sops.secrets = {
      "crowdsec/bouncer-key-traefik" = {
        owner = "traefik";
      };
    };

    # Crowdsec middleware
    services.traefik.dynamicConfigOptions = lib.mkIf config.services.crowdsec.enable {
      http.middlewares.crowdsec.plugin.crowdsec-bouncer = {
        enabled = true;
        crowdsecLapiHost = config.services.crowdsec.settings.config.api.server.listen_uri;
        crowdsecLapiKeyFile = config.sops.secrets."crowdsec/bouncer-key-traefik".path;
      };
    };

    # Register the Traefik plugin bouncer using the pre-shared key from sops
    systemd.services.crowdsec-register-traefik-bouncer = lib.mkIf config.services.crowdsec.enable {
      description = "Register CrowdSec bouncer for Traefik";
      after = [ "crowdsec.service" ];
      requires = [ "crowdsec.service" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      path = [ "/run/current-system/sw" ];
      script = ''
        if ! cscli bouncers list | grep -q "traefik-plugin"; then
          cscli bouncers add traefik-plugin --key "$(cat ${
            config.sops.secrets."crowdsec/bouncer-key-traefik".path
          })"
        fi
      '';
    };
  };
}
