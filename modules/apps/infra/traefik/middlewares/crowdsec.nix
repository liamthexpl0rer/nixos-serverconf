{
  flake.modules.nixos.traefik = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      "crowdsec/bouncer-key-traefik" = { owner = "traefik"; };
    };

    # Crowdsec middleware
    services.traefik.dynamicConfigOptions = {
      http.middlewares.crowdsec.plugin.crowdsec-bouncer = {
        enabled = true;
        crowdseclapikey = config.sops.placeholder."crowdsec/bouncer-key-traefik";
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
  };
}