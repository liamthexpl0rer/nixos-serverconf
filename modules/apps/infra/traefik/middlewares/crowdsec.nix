{
  flake.modules.nixos.traefik = { lib, config, ... }: {
    sops.secrets = {
      "crowdsec/bouncer-key-traefik" = { owner = config.services.traefik.user; };
    };

    # Crowdsec middleware
    services.traefik.dynamicConfigOptions = {
      http.middlewares.crowdsec.plugin.crowdsec-bouncer = {
        enabled = true;
        crowdsecLapiKeyFile = config.sops.secrets."crowdsec/bouncer-key-traefik".path;
        forwardedHeadersCustomName = "X-Real-Ip";

        # IP ranges for BunnyCDN
        forwardedHeadersTrustedIps = [
            "109.224.228.0/23"
            "109.224.230.0/23"
            "38.92.173.0/24"
            "91.200.176.0/24"
            "103.180.114.0/24"
            "103.180.115.0/24"
            "107.150.176.0/24"
            "109.104.146.0/24"
            "109.104.147.0/24"
            "157.53.226.0/24"
            "2400:52e0:1::/48"
            "2400:52e0:2::/48"
            "2400:52e0:1500::/48"
            "2400:52e0:1501::/48"
            "2400:52e0:1502::/48"
            "2400:52e0:1690::/48"
            "2400:52e0:1a00::/48"
            "2400:52e0:1a01::/48"
            "2400:52e0:1a02::/48"
            "2400:52e0:1a03::/48"
        ];
      };
    };

    # Traefik-specific CrowdSec configuration
    services.crowdsec = lib.mkIf config.services.crowdsec.enable {
      extraGroups = [ "traefik" ];
      hub.collections = [ "crowdsecurity/traefik" ];
      acquisitions = [
        {
          filenames = [ "/var/log/traefik/access.log" ];
          labels.type = "traefik";
        }
      ];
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
      path = [ "/run/current-system/sw" ];  # makes the wrapped cscli available
      script = ''
        if ! cscli bouncers list | grep -q "traefik-plugin"; then
          cscli bouncers add traefik-plugin --key "$(cat ${config.sops.secrets."crowdsec/bouncer-key-traefik".path})"
        fi
      '';
    };
  };
}