{
  flake.modules.nixos.base = { hostConfig, ... }: {
    networking = {
      hostName = hostConfig.name;
      useDHCP = false;
    };

    services.resolved = {
      enable = true;
      settings.Resolve = {
        LLMNR = false;
        FallbackDNS = [
          "1.1.1.1"
          "8.8.8.8"
          "2606:4700:4700::1111"
          "2001:4860:4860::8888"
        ];
        MulticastDNS = false;
      };
    };

    # Don't accept RAs
    boot.kernel.sysctl = {
      "net.ipv6.conf.default.accept_ra" = 0;
      "net.ipv6.conf.all.accept_ra" = 0;
    };
  };
}
