{
  flake.modules.nixos.headscale = { config, ... }: {
    # SOPS secrets
    sops = {
      secrets = {
        # Headscale configuration
        "headscale/domain" = { };

        # OIDC configuration
        "headscale/oidc/issuer" = { };
        "headscale/oidc/client_id" = { };
        "headscale/oidc/client_secret" = { };
      };
      # YAML file
      templates."headscale.yaml".content = ''
        server_url: https://${config.sops.placeholder."headscale/domain"}
        listen_addr: 0.0.0.0:8080
        metrics_listen_addr: 127.0.0.1:9090
        grpc_listen_addr: 127.0.0.1:50443
        grpc_allow_insecure: false

        noise:
          private_key_path: /var/lib/headscale/noise_private.key

        prefixes:
          v4: 100.64.0.0/10
          v6: fd7a:115c:a1e0::/48
          allocation: sequential

        derp:
          server:
            enabled: false
            region_id: 999
            region_code: "headscale"
            region_name: "Headscale Embedded DERP"
            verify_clients: true
            stun_listen_addr: "0.0.0.0:3478"
            private_key_path: /var/lib/headscale/derp_server_private.key
            automatically_add_embedded_derp_region: true
            ipv4: 1.2.3.4
            ipv6: 2001:db8::1

          urls:
            - https://controlplane.tailscale.com/derpmap/default
          paths: []
          auto_update_enabled: true
          update_frequency: 24h

        disable_check_updates: false
        ephemeral_node_inactivity_timeout: 30m

        database:
          type: sqlite
          debug: false
          gorm:
            prepare_stmt: true
            parameterized_queries: true
            skip_err_record_not_found: true
            slow_threshold: 1000

          sqlite:
            path: /var/lib/headscale/db.sqlite
            write_ahead_log: true
            wal_autocheckpoint: 1000

        acme_url: https://acme-v02.api.letsencrypt.org/directory
        acme_email: ""
        tls_letsencrypt_hostname: ""
        tls_letsencrypt_cache_dir: /var/lib/headscale/cache
        tls_letsencrypt_challenge_type: HTTP-01
        tls_letsencrypt_listen: ":http"
        tls_cert_path: ""
        tls_key_path: ""

        log:
          level: info
          format: text

        policy:
          mode: database
          path: ""

        dns:
          magic_dns: false
          base_domain: hs.net
          override_local_dns: true
          nameservers:
            global:
              - 49.12.67.122
              - 91.99.154.175
              - 2a01:4f8:c013:29d::122
              - 2a01:4f8:c010:8c35::175
              - 10.0.10.1
            split: {}

          search_domains: []
          extra_records: []

        unix_socket: /var/run/headscale/headscale.sock
        unix_socket_permission: "0770"

        oidc:
          only_start_if_oidc_is_available: true
          issuer: ${config.sops.placeholder."headplane/oidc/issuer"}
          client_id: ${config.sops.placeholder."headplane/oidc/client_id"}
          client_secret: ${config.sops.placeholder."headplane/oidc/client_secret"}
          use_expiry_from_token: false
          scope: [ "openid", "profile", "email", "groups" ]
          allowed_groups:
            - headscale-user

          pkce:
            enabled: true
            method: S256

        logtail:
          enabled: false

        randomize_client_port: true
      '';
    };
  };
}