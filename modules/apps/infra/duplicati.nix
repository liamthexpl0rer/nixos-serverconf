{
  flake.modules.nixos.duplicati = { config, hostConfig, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        "duplicati/secret" = { };

        # SMTP mail
        "mail/smtp/password" = { };
      };
      templates = {
        "duplicati.env".content = ''
          SETTINGS_ENCRYPTION_KEY=${config.sops.placeholder."duplicati/secret"}
        '';
        "duplicati-params.txt".content = ''
          --webservice-allowedhostnames=${config.my.duplicati.domain}

          --send-mail-url=smtps://${config.my.mail.smtp.host}:${toString config.my.mail.smtp.port}/
          --send-mail-subject=Duplicati %PARSEDRESULT%, %OPERATIONNAME% report for %backup-name%
          --send-mail-to=${config.my.mail.contact}
          --send-mail-username=${config.my.mail.smtp.username}
          --send-mail-password=${config.sops.placeholder."mail/smtp/password"}
          --send-mail-from=Duplicati on ${hostConfig.name} <${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}>
          --send-mail-any-operation=true
          --send-mail-level=All
        '';
      };
    };

    # ACLs for accessing files
    systemd.services.duplicati.serviceConfig = {
      AmbientCapabilities = [ "CAP_DAC_READ_SEARCH" ];
      CapabilityBoundingSet = [ "CAP_DAC_READ_SEARCH" ];
    };

    # Set environment variables
    systemd.services.duplicati.serviceConfig = {
      EnvironmentFile = config.sops.templates."duplicati.env".path;
    };

    # Configuration
    services.duplicati = {
      enable = true;
      parametersFile = config.sops.templates."duplicati-params.txt".path;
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