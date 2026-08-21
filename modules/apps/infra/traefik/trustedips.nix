{
  flake.modules.nixos.traefik = { config, pkgs, ... }: {
    # Systemd configuration
    systemd = {
      services.bunny-trustedips-update = {
        description = "Update Bunny edge IPs for Traefik trustedIPs";
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        before = [ "traefik.service" ];
        wantedBy = [ "multi-user.target" ];
        path = [
          pkgs.curl
          pkgs.diffutils
        ];
        serviceConfig = {
          Type = "oneshot";
          Restart = "on-failure";
          RestartSec = "5min";
        };
        script = ''
          set -euo pipefail

          v4=$(curl -fs https://api.bunny.net/system/edgeserverlist/plain | tr -d '\r')
          v6=$(curl -fs https://api.bunny.net/system/edgeserverlist/IPv6/plain | tr -d '\r')

          ips=$(printf '%s\n%s\n' "$v4" "$v6" | paste -sd, - | sed 's/,/","/g')

          install -d -m 0755 /var/lib/bunny-ips
          tmp=$(mktemp)
          printf "BUNNY_TRUSTED_IPS='%s'\n" "$ips" > "$tmp"

          if ! cmp -s "$tmp" /var/lib/bunny-ips/traefik.env; then
            install -Dm600 "$tmp" /var/lib/bunny-ips/traefik.env
            systemctl --no-block try-restart traefik.service
          fi
          rm -f "$tmp"
        '';
      };
      timers.bunny-trustedips-update = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = "Mon *-*-* 01:00:00";
          Persistent = true;
          Unit = "bunny-trustedips-update.service";
        };
      };
      tmpfiles.rules = [
        "f /var/lib/bunny-ips/traefik.env 0600 root root - BUNNY_TRUSTED_IPS=''"
      ];
    };
  };
}
