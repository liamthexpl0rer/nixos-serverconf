{
  flake.modules.nixos.authentik = { pkgs, config, lib, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # SMTP mail configuration
        "mail/smtp/from" = { };
        "mail/smtp/host" = { };
        "mail/smtp/port" = { };
        "mail/smtp/username" = { };
        "mail/smtp/password" = { };

        # Authentik configuration
        "authentik/domain" = { };
        "authentik/secret" = { };
        "authentik/postgresql/password" = { };
      };
      # Environment file
      templates."docker-authentik.env".content = ''
        AUTHENTIK_EMAIL__FROM=${config.sops.placeholder."mail/smtp/from"}
        AUTHENTIK_EMAIL__HOST=${config.sops.placeholder."mail/smtp/host"}
        AUTHENTIK_EMAIL__PASSWORD=${config.sops.placeholder."mail/smtp/password"}
        AUTHENTIK_EMAIL__PORT=${config.sops.placeholder."mail/smtp/port"}
        AUTHENTIK_EMAIL__TIMEOUT=10
        AUTHENTIK_EMAIL__USERNAME=${config.sops.placeholder."mail/smtp/username"}
        AUTHENTIK_EMAIL__USE_SSL=false
        AUTHENTIK_EMAIL__USE_TLS=true
        AUTHENTIK_ERROR_REPORTING__ENABLED=false
        AUTHENTIK_POSTGRESQL__HOST=postgres
        AUTHENTIK_POSTGRESQL__NAME=authentik
        AUTHENTIK_POSTGRESQL__PASSWORD=${config.sops.placeholder."authentik/postgresql/password"}
        AUTHENTIK_POSTGRESQL__USER=authentik
        AUTHENTIK_REDIS__HOST=redis
        AUTHENTIK_SECRET_KEY=${config.sops.placeholder."authentik/secret"}
      '';
    };

    # Runtime
    virtualisation.docker = {
      enable = true;
      autoPrune.enable = true;
    };
    virtualisation.oci-containers.backend = "docker";

    # Containers
    virtualisation.oci-containers.containers."authentik-redis" = {
      image = "docker.io/library/redis:alpine";
      volumes = [
        "authentik_redis:/data:rw"
      ];
      cmd = [ "--save" "60" "1" "--loglevel" "warning" ];
      log-driver = "journald";
      extraOptions = [
        "--health-cmd=redis-cli ping | grep PONG"
        "--health-interval=30s"
        "--health-retries=5"
        "--health-start-period=20s"
        "--health-timeout=3s"
        "--network-alias=redis"
        "--network=authentik_backend"
      ];
    };
    systemd.services."docker-authentik-redis" = {
      serviceConfig = {
        Restart = lib.mkOverride 90 "always";
        RestartMaxDelaySec = lib.mkOverride 90 "1m";
        RestartSec = lib.mkOverride 90 "100ms";
        RestartSteps = lib.mkOverride 90 9;
      };
      after = [
        "docker-network-authentik_backend.service"
        "docker-volume-authentik_redis.service"
      ];
      requires = [
        "docker-network-authentik_backend.service"
        "docker-volume-authentik_redis.service"
      ];
      partOf = [
        "docker-compose-authentik-root.target"
      ];
      wantedBy = [
        "docker-compose-authentik-root.target"
      ];
    };
    virtualisation.oci-containers.containers."authentik-server" = {
      image = "ghcr.io/goauthentik/server:2026.2";
      environmentFiles = [
        "${config.sops.templates."docker-authentik.env".path}"
      ];
      volumes = [
        "/opt/docker/authentik/data/custom-templates:/templates:rw"
        "/opt/docker/authentik/media:/media:rw"
      ];
      networks = [
        "authentik_backend"
        "frontend"
        "db-net"
      ];
      cmd = [ "server" ];
      labels = {
        "traefik.enable" = "true";
        "traefik.http.middlewares.authentik-headers.headers.customrequestheaders.X-Forwarded-Proto" = "https";
        "traefik.http.routers.authentik.entrypoints" = "websecure";
        "traefik.http.routers.authentik.middlewares" = "default@file, crowdsec@file";
        "traefik.http.routers.authentik.rule" = "Host(`${builtins.readFile config.sops.secrets."authentik/domain".path}`)";
        "traefik.http.routers.authentik.tls" = "true";
        "traefik.http.routers.authentik.tls.certresolver" = "letsencrypt";
        "traefik.http.services.authentik.loadbalancer.server.port" = "9000";
      };
      dependsOn = [
        "authentik-redis"
      ];
      log-driver = "journald";
    };
    systemd.services."docker-authentik-server" = {
      serviceConfig = {
        Restart = lib.mkOverride 90 "always";
        RestartMaxDelaySec = lib.mkOverride 90 "1m";
        RestartSec = lib.mkOverride 90 "100ms";
        RestartSteps = lib.mkOverride 90 9;
      };
      after = [
        "docker-network-authentik_backend.service"
      ];
      requires = [
        "docker-network-authentik_backend.service"
      ];
      partOf = [
        "docker-compose-authentik-root.target"
      ];
      wantedBy = [
        "docker-compose-authentik-root.target"
      ];
    };

    virtualisation.oci-containers.containers."authentik-worker" = {
      image = "ghcr.io/goauthentik/server:2026.2";
      environmentFiles = [
        "${config.sops.templates."docker-authentik.env".path}"
      ];
      volumes = [
        "/root/docker/data/certs:/certs:rw"
        "/root/docker/data/custom-templates:/templates:rw"
        "/root/docker/data/media:/media:rw"
        "/var/run/docker.sock:/var/run/docker.sock:ro"
      ];
      networks = [
        "authentik_backend"
      ];
      cmd = [ "worker" ];
      dependsOn = [
        "authentik-redis"
      ];
      user = "root";
      log-driver = "journald";
    };
    systemd.services."docker-authentik-worker" = {
      serviceConfig = {
        Restart = lib.mkOverride 90 "always";
        RestartMaxDelaySec = lib.mkOverride 90 "1m";
        RestartSec = lib.mkOverride 90 "100ms";
        RestartSteps = lib.mkOverride 90 9;
      };
      after = [
        "docker-network-authentik_backend.service"
      ];
      requires = [
        "docker-network-authentik_backend.service"
      ];
      partOf = [
        "docker-compose-authentik-root.target"
      ];
      wantedBy = [
        "docker-compose-authentik-root.target"
      ];
    };

    # Networks
    systemd.services."docker-network-authentik_backend" = {
      path = [ pkgs.docker ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStop = "docker network rm -f authentik_backend";
      };
      script = ''
        docker network inspect authentik_backend || docker network create authentik_backend --internal
      '';
      partOf = [ "docker-compose-authentik-root.target" ];
      wantedBy = [ "docker-compose-authentik-root.target" ];
    };

    # Volumes
    systemd.services."docker-volume-authentik_redis" = {
      path = [ pkgs.docker ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        docker volume inspect authentik_redis || docker volume create authentik_redis
      '';
      partOf = [ "docker-compose-authentik-root.target" ];
      wantedBy = [ "docker-compose-authentik-root.target" ];
    };

    # Root service
    # When started, this will automatically create all resources and start
    # the containers. When stopped, this will teardown all resources.
    systemd.targets."docker-compose-authentik-root" = {
      unitConfig = {
        Description = "Root target generated by compose2nix.";
      };
      wantedBy = [ "multi-user.target" ];
    };
  };
}