{
  flake.modules.nixos.netdata = { config, pkgs, ... }: {
    # SOPS secret
    sops = {
      secrets."netdata/claimtoken" = { };
      templates."netdata.env".content = ''
        NETDATA_CLAIM_TOKEN=${config.sops.placeholder."netdata/claimtoken"}
      '';
    };

    services.netdata = {
      enable = true;

      config.global = {
        "memory mode" = "ram";
        "debug log" = "none";
        "access log" = "none";
        "error log" = "syslog";
      };
    };

    systemd.services.netdata.serviceConfig.EnvironmentFile =
      config.sops.templates."netdata.env".path;
  };
}
