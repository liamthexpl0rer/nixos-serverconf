{
  flake.modules.nixos.nextcloud = { pkgs, config, lib, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # SMTP mail configuration
        "mail/smtp/from" = { };
        "mail/smtp/host" = { };
        "mail/smtp/port" = { };
        "mail/smtp/username" = { };
        "mail/smtp/password" = { };

        # Nextcloud configuration
        "nak-nextcloud/domain" = { };
        "nak-nextcloud/trusted-domains" = { };
        "nak-nextcloud/mail/domain" = { };
        "nak-nextcloud/mail/from-address" = { };
        "nak-nextcloud/postgresql/password" = { };

        # Onlyoffice configuration
        "nak-onlyoffice/domain" = { };
        "nak-onlyoffice/jwt-secret" = { };
      };
      # Environment files
      templates = {
        "docker-nextcloud.env".content = ''
          MAIL_DOMAIN=${config.sops.placeholder."nak-nextcloud/mail/domain"}
          MAIL_FROM_ADDRESS=${config.sops.placeholder."nak-nextcloud/mail/from-address"}
          NEXTCLOUD_TRUSTED_DOMAINS=${config.sops.placeholder."nak-nextcloud/trusted-domains"}
          OVERWRITECLIURL=https://${config.sops.placeholder."nak-nextcloud/domain"}
          OVERWRITEHOST=${config.sops.placeholder."nak-nextcloud/domain"}
          OVERWRITEPROTOCOL=https
          POSTGRES_DB=nextcloud
          POSTGRES_HOST=postgres
          POSTGRES_PASSWORD=${config.sops.placeholder."nak-nextcloud/postgresql/password"}
          POSTGRES_USER=nextcloud
          REDIS_HOST=redis
          SMTP_HOST=${config.sops.placeholder."mail/smtp/host"}
          SMTP_NAME=${config.sops.placeholder."mail/smtp/username"}
          SMTP_PASSWORD=${config.sops.placeholder."mail/smtp/password"}
          SMTP_PORT=${config.sops.placeholder."mail/smtp/port"}
          SMTP_SECURE=tls
          TRUSTED_PROXIES=172.19.0.3/16
          TZ=Europe/Berlin
        '';
        "docker-onlyoffice.env".content = ''
          JWT_HEADER=Authorization
          JWT_SECRET=${config.sops.placeholder."nak-onlyoffice/jwt-secret"}
        '';
      };
    };

    # Runtime
    virtualisation.docker = {
      enable = true;
      autoPrune.enable = true;
    };
    virtualisation.oci-containers.backend = "docker";

    # Containers
    virtualisation.oci-containers.containers."nextcloud-cron" = {
      image = "nextcloud:latest";
      volumes = [
        "/opt/docker/nextcloud:/var/www/html:rw"
      ];
      dependsOn = [
        "nextcloud-redis"
      ];
      entrypoint = "/cron.sh";
      log-driver = "journald";
      extraOptions = [
        "--network-alias=cron"
        "--network=db-net"
        "--network=nextcloud_backend"
      ];
    };
    systemd.services."docker-nextcloud-cron" = {
      serviceConfig = {
        Restart = lib.mkOverride 90 "always";
        RestartMaxDelaySec = lib.mkOverride 90 "1m";
        RestartSec = lib.mkOverride 90 "100ms";
        RestartSteps = lib.mkOverride 90 9;
      };
      after = [
        "docker-network-nextcloud_backend.service"
      ];
      requires = [
        "docker-network-nextcloud_backend.service"
      ];
      partOf = [
        "docker-compose-nextcloud-root.target"
      ];
      wantedBy = [
        "docker-compose-nextcloud-root.target"
      ];
    };
    virtualisation.oci-containers.containers."nextcloud-onlyoffice" = {
      image = "onlyoffice/documentserver";
      environmentFiles = [
        "${config.sops.templates."docker-onlyoffice.env".path}"
      ];
      labels = {
        "traefik.enable" = "true";
        "traefik.http.routers.onlyoffice.entrypoints" = "websecure";
        "traefik.http.routers.onlyoffice.rule" = "Host(`${builtins.readFile config.sops.secrets."nak-onlyoffice/domain".path}`)";
        "traefik.http.routers.onlyoffice.tls" = "true";
        "traefik.http.routers.onlyoffice.tls.certresolver" = "letsencrypt";
        "traefik.http.services.onlyoffice.loadbalancer.server.port" = "80";
      };
      log-driver = "journald";
      extraOptions = [
        "--network-alias=onlyoffice"
        "--network=frontend"
        "--network=nextcloud_backend"
      ];
    };
    systemd.services."docker-nextcloud-onlyoffice" = {
      serviceConfig = {
        Restart = lib.mkOverride 90 "always";
        RestartMaxDelaySec = lib.mkOverride 90 "1m";
        RestartSec = lib.mkOverride 90 "100ms";
        RestartSteps = lib.mkOverride 90 9;
      };
      after = [
        "docker-network-nextcloud_backend.service"
      ];
      requires = [
        "docker-network-nextcloud_backend.service"
      ];
      partOf = [
        "docker-compose-nextcloud-root.target"
      ];
      wantedBy = [
        "docker-compose-nextcloud-root.target"
      ];
    };
    virtualisation.oci-containers.containers."nextcloud-redis" = {
      image = "redis:8";
      log-driver = "journald";
      extraOptions = [
        "--network-alias=redis"
        "--network=nextcloud_backend"
      ];
    };
    systemd.services."docker-nextcloud-redis" = {
      serviceConfig = {
        Restart = lib.mkOverride 90 "always";
        RestartMaxDelaySec = lib.mkOverride 90 "1m";
        RestartSec = lib.mkOverride 90 "100ms";
        RestartSteps = lib.mkOverride 90 9;
      };
      after = [
        "docker-network-nextcloud_backend.service"
      ];
      requires = [
        "docker-network-nextcloud_backend.service"
      ];
      partOf = [
        "docker-compose-nextcloud-root.target"
      ];
      wantedBy = [
        "docker-compose-nextcloud-root.target"
      ];
    };
    virtualisation.oci-containers.containers."nextcloud-server" = {
      image = "nextcloud:latest";
      environmentFiles = [
        "${config.sops.templates."docker-nextcloud.env".path}"
      ];
      volumes = [
        "/opt/docker/nextcloud:/var/www/html:rw"
      ];
      labels = {
        "traefik.enable" = "true";
        "traefik.http.middlewares.nextcloud_redirectregex.redirectregex.permanent" = "true";
        "traefik.http.middlewares.nextcloud_redirectregex.redirectregex.regex" = "https://(.*)/.well-known/(?:card|cal)dav";
        "traefik.http.middlewares.nextcloud_redirectregex.redirectregex.replacement" = "https://\${1}/remote.php/dav";
        "traefik.http.routers.nextcloud.entrypoints" = "websecure";
        "traefik.http.routers.nextcloud.middlewares" = "nextcloud_redirectregex@docker, default@file";
        "traefik.http.routers.nextcloud.rule" = "Host(`${builtins.readFile config.sops.secrets."nak-nextcloud/domain".path}`)";
        "traefik.http.routers.nextcloud.tls" = "true";
        "traefik.http.routers.nextcloud.tls.certresolver" = "letsencrypt";
        "traefik.http.services.nextcloud.loadbalancer.server.port" = "80";
      };
      dependsOn = [
        "nextcloud-redis"
      ];
      log-driver = "journald";
      extraOptions = [
        "--network-alias=server"
        "--network=db-net"
        "--network=frontend"
        "--network=nextcloud_backend"
      ];
    };
    systemd.services."docker-nextcloud-server" = {
      serviceConfig = {
        Restart = lib.mkOverride 90 "always";
        RestartMaxDelaySec = lib.mkOverride 90 "1m";
        RestartSec = lib.mkOverride 90 "100ms";
        RestartSteps = lib.mkOverride 90 9;
      };
      after = [
        "docker-network-nextcloud_backend.service"
      ];
      requires = [
        "docker-network-nextcloud_backend.service"
      ];
      partOf = [
        "docker-compose-nextcloud-root.target"
      ];
      wantedBy = [
        "docker-compose-nextcloud-root.target"
      ];
    };

    # Networks
    systemd.services."docker-network-nextcloud_backend" = {
      path = [ pkgs.docker ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStop = "docker network rm -f nextcloud_backend";
      };
      script = ''
        docker network inspect nextcloud_backend || docker network create nextcloud_backend
      '';
      partOf = [ "docker-compose-nextcloud-root.target" ];
      wantedBy = [ "docker-compose-nextcloud-root.target" ];
    };

    # Root service
    # When started, this will automatically create all resources and start
    # the containers. When stopped, this will teardown all resources.
    systemd.targets."docker-compose-nextcloud-root" = {
      unitConfig = {
        Description = "Root target generated by compose2nix.";
      };
      wantedBy = [ "multi-user.target" ];
    };
  };
}
