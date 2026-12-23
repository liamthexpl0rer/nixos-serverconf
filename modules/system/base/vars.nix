{
  flake.modules.nixos.base =
    { lib, config, ... }:
    let
      inherit (lib) mkOption mkDefault types;
      str = mkOption { type = types.str; };
      int = mkOption { type = types.int; };
    in
    {
      options.my = {
        # Global domains
        domain = mkOption {
          type = types.nullOr types.str;
          default = null;
        };

        # Mail
        mail = {
          contact = mkOption {
            type = types.str;
            default = "me@example.com";
          };
          smtp = {
            username = str;
            from_address = str;
            from_domain = str;
            host = str;
            port = int;
          };
        };

        duplicati.domain = str;
        grafana.domain = str;
        loki.domain = str;
        prometheus.domain = str;
        uptime-kuma.domain = str;

        authelia = {
          domain = str;
          oidcClients = mkOption {
            type = types.listOf (types.attrsOf types.anything);
            default = [ ];
          };
        };

        headscale.domain = str;
        headplane.domain = str;

        nextcloud = {
          domain = str;
          dataDir = mkOption {
            type = types.nullOr types.str;
            default = null;
          };
        };

        emby = {
          domain = str;
          dataDir = mkOption {
            type = types.nullOr types.str;
            default = null;
          };
        };

        immich.domain = str;

        synapse = {
          domain = str;
          server_name = str;
          oidc.issuer = str;
        };

        linkstack.domain = str;
        murmur.domain = str;

        radicle.domains = {
          web = str;
          p2p = str;
        };

        vaultwarden.domain = str;
        send.domain = str;
        forgejo.domain = str;
      };

      # Default options with reference
      config.my = {
        mail.smtp.username = mkDefault "${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}";

        duplicati.domain = mkDefault "backup.${config.my.domain}";
        grafana.domain = mkDefault "grafana.${config.my.domain}";
        loki.domain = mkDefault "loki.${config.my.domain}";
        prometheus.domain = mkDefault "prometheus.${config.my.domain}";
        uptime-kuma.domain = mkDefault "uptime-kuma.${config.my.domain}";

        authelia.domain = mkDefault "auth.${config.my.domain}";

        headscale.domain = mkDefault "headscale.${config.my.domain}";
        headplane.domain = mkDefault "headplane.${config.my.domain}";

        synapse = {
          domain = mkDefault "chat.${config.my.domain}";
          server_name = mkDefault config.my.domain;
        };

        linkstack.domain = mkDefault "link.${config.my.domain}";
        murmur.domain = mkDefault "voice.${config.my.domain}";

        radicle.domains = {
          web = mkDefault "rad.${config.my.domain}";
          p2p = mkDefault "rad-p2p.${config.my.domain}";
        };

        vaultwarden.domain = mkDefault "vault.${config.my.domain}";
        send.domain = mkDefault "send.${config.my.domain}";
        immich.domain = mkDefault "immich.${config.my.domain}";
        forgejo.domain = mkDefault "forgejo.${config.my.domain}";
        nextcloud.domain = mkDefault "cloud.${config.my.domain}";
        emby.domain = mkDefault "emby.${config.my.domain}";
      };
    };
}
