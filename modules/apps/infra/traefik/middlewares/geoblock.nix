{
  flake.modules.nixos.traefik = {
    # Geoblock middleware(s)
    services.traefik.dynamicConfigOptions = {
      # Allow only germany IPs
      http.middlewares.geoblock-de.plugin.geoblock = {
        allowLocalRequests = true;
        logLocalRequests = false;
        logAllowedRequests = false;
        logApiRequests = true;
        api = "https://get.geojs.io/v1/ip/country/{ip}";
        apiTimeoutMs = 750;
        cacheSize = 15;
        forceMonthlyUpdate = true;
        allowUnknownCountries = false;
        unknownCountryApiResponse = "nil";
        countries = [ "DE" ];
      };
    };
  };
}
