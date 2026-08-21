{
  flake.modules.nixos.firewall-bunny = { config, pkgs, ... }: {
    # Enable nftables
    networking.nftables.enable = true;

    # Configure systemd service and timer
    systemd = {
      services.bunny-firewall-update = {
        description = "Update Bunny CDN firewall allowlist";
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        path = [
          pkgs.nftables
          pkgs.curl
        ];
        serviceConfig = {
          Type = "oneshot";
          Restart = "on-failure";
          RestartSec = "5min";
        };
        script = ''
          set -euo pipefail
          v4=$(curl -fs https://api.bunny.net/system/edgeserverlist/plain | tr -d '\r' | paste -sd, -)
          v6=$(curl -fs https://api.bunny.net/system/edgeserverlist/IPv6/plain | tr -d '\r' | paste -sd, -)

          nft -f - <<EOF
          table inet bunny-filter {
            set bunny_v4 { type ipv4_addr; flags interval; elements = { $v4 } }
            set bunny_v6 { type ipv6_addr; flags interval; elements = { $v6 } }
            chain input {
              type filter hook input priority -10; policy accept;
              tcp dport { 80, 443 } ip saddr @bunny_v4 accept
              tcp dport { 80, 443 } ip6 saddr @bunny_v6 accept
              tcp dport { 80, 443 } drop
            }
          }
          EOF
        '';
      };
      timers.bunny-firewall-update = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnBootSec = "30s";
          OnUnitActiveSec = "1day";
          Unit = "bunny-firewall-update.service";
        };
      };
    };
  };
}
