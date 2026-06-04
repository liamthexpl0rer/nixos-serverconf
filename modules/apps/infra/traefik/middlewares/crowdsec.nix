{
  flake.modules.nixos.traefik = { lib, config, pkgs, ... }: {
    sops.secrets = {
      "crowdsec/bouncer-key-traefik" = { owner = "traefik"; };
    };

    # Fetch BunnyCDN IPs and write the crowdsec middleware config into Traefik's watched directory.
    # Runs at boot and weekly so the IP list stays current without a NixOS rebuild.
    systemd.services.traefik-update-crowdsec-ips = {
      description = "Update BunnyCDN IPs for Traefik CrowdSec middleware";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        User = "traefik";
        Group = "traefik";
      };
      path = [ pkgs.curl pkgs.jq ];
      script = ''
        IPS=$(curl -sf https://bunnycdn.com/api/system/edgeserverlist) || {
          echo "Failed to fetch BunnyCDN IP list, keeping existing config"
          exit 0
        }

        IP_ARRAY=$(echo "$IPS" | jq -R . | jq -s .)

        jq -n --argjson ips "$IP_ARRAY" '{
          http: {
            middlewares: {
              crowdsec: {
                plugin: {
                  "crowdsec-bouncer": {
                    enabled: true,
                    crowdsecLapiHost: "localhost:8080",
                    crowdsecLapiKeyFile: "${config.sops.secrets."crowdsec/bouncer-key-traefik".path}",
                    forwardedHeadersCustomName: "X-Real-Ip",
                    forwardedHeadersTrustedIps: $ips
                  }
                }
              }
            }
          }
        }' > /var/lib/traefik/dynamic/crowdsec-middleware.json
      '';
    };

    systemd.timers.traefik-update-crowdsec-ips = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "weekly";
        Persistent = true;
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
          cscli bouncers add traefik-plugin --key "$(cat ${config.sops.secrets."crowdsec/bouncer-key-traefik".path})"
        fi
      '';
    };
  };
}
