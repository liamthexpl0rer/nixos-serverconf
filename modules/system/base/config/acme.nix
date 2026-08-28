{
  flake.modules.nixos.base = { config, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        "acme/dns/bunny-key" = { };
        "acme/p-actalis/kid" = { };
        "acme/p-actalis/hmac" = { };
      };
      templates."acme.env".content = ''
        BUNNY_API_KEY=${config.sops.placeholder."acme/dns/bunny-key"}
        BUNNY_POLLING_INTERVAL=15
        BUNNY_PROPAGATION_TIMEOUT=600
        LEGO_EAB_KID=${config.sops.placeholder."acme/p-actalis/kid"}
        LEGO_EAB_HMAC=${config.sops.placeholder."acme/p-actalis/hmac"}
      '';
    };

    security.acme = {
      acceptTerms = true;
      defaults = {
        email = config.my.mail.contact;
        server = "https://acme-api.actalis.com/acme/directory";
        dnsProvider = "bunny";
        environmentFile = config.sops.templates."acme.env".path;
        extraLegoFlags = [ "--eab" ];
      };
    };
  };
}
