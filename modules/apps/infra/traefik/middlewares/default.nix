{
  flake.modules.nixos.traefik = { config, ... }: {
    # Default middleware
    services.traefik.dynamicConfigOptions = {
      http.middlewares = {
        default.chain.middlewares = [
          "default-security-headers"
          "gzip"
        ];
        default-security-headers.headers = {
          browserXssFilter = true;
          contentTypeNosniff = true;
          forceSTSHeader = true;
          frameDeny = true;
          stsIncludeSubdomains = true;
          stsPreload = true;
          stsSeconds = 31536000;
          customFrameOptionsValue = "SAMEORIGIN";
          customResponseHeaders = {
            Referrer-Policy = "strict-origin-when-cross-origin";
            Content-Security-Policy = "frame-ancestors 'self' https://*.${config.my.domain}";
            Permissions-Policy = "geolocation=(), microphone=(), camera=()";
          };
        };
        gzip = {
          compress = { };
        };
      };
    };
  };
}
