{
  flake.modules.nixos.duplicati = { config, pkgs, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        "duplicati/secret" = { };
      };
      templates."duplicati.env".content = ''
        SETTINGS_ENCRYPTION_KEY=${config.sops.placeholder."duplicati/secret"}
      '';
    };

    # ACLs for accessing files
    fileSystems."/".options = [ "acl" ];
    system.activationScripts.duplicatiAcl = {
      text = ''
        ${pkgs.acl}/bin/setfacl -R -m u:duplicati:rX /var/lib
        ${pkgs.acl}/bin/setfacl -R -d -m u:duplicati:rX /var/lib
        ${pkgs.acl}/bin/setfacl -R -m u:duplicati:rX /opt
        ${pkgs.acl}/bin/setfacl -R -d -m u:duplicati:rX /opt
      '';
      deps = [ "users" ];
    };

    # Set environment variables
    systemd.services.duplicati.serviceConfig = {
      EnvironmentFile = config.sops.templates."duplicati.env".path;
    };

    # Configuration
    services.duplicati = {
      enable = true;
      parameters = ''
        --webservice-allowedhostnames=${config.my.duplicati.domain}
      '';
    };

    # Traefik Proxy
    services.traefik.dynamicConfigOptions = {
      http = {
        # Duplicati router
        routers.duplicati = {
          service = "duplicati";
          entrypoints = "websecure";
          rule = "Host(`${config.my.duplicati.domain}`)";
          middlewares = [ "authentik@file" ];
          tls.certresolver = "letsencrypt";
        };

        # Duplicati service
        services.duplicati.loadbalancer.servers = [{ url = "http://localhost:8200"; }];
      };
    };
  };
}