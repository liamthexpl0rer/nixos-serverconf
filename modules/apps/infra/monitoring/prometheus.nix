{
  flake.modules.nixos.monitoring = { config, ... }: {
    # SOPS secrets
    sops.secrets = {
      "monitoring/prometheus/credentials" = {
        owner = "traefik";
      };

      "mail/smtp/password" = { };
    };

    services.prometheus = {
      enable = true;
      port = 9001;
      extraFlags = [ "--web.enable-remote-write-receiver" ];
      alertmanagers = [
        {
          scheme = "http";
          static_configs = [
            {
              targets = [
                "127.0.0.1:${toString config.services.prometheus.alertmanager.port}"
              ];
            }
          ];
        }
      ];

      # Alert rules
      # Mostly copied from [firecat53](https://git.firecat53.me/firecat53/nixos/src/commit/f692d0db17989cf678b611c7fa75a630d1f605d4/hosts/vps/services/prometheus.nix#L62)
      rules = [
        (builtins.toJSON {
          groups = [
            {
              name = "targets";
              rules = [
                {
                  alert = "PrometheusTargetMissing";
                  expr = "up == 0";
                  for = "2m";
                  labels.severity = "critical";
                  annotations = {
                    summary = "Prometheus target missing (instance {{ $labels.instance }})";
                    description = "A Prometheus target has disappeared. An exporter might be crashed.\n  VALUE = {{ $value }}\n  LABELS = {{ $labels }}";
                  };
                }
              ];
            }
            {
              name = "host";
              rules = [
                {
                  alert = "HostSystemdServiceCrashed";
                  expr = "node_systemd_unit_state{state='failed'} == 1";
                  for = "1m";
                  labels.severity = "warning";
                  annotations = {
                    summary = "Host systemd service crashed (instance {{ $labels.instance }})";
                    description = "systemd service crashed\n  VALUE = {{ $value }}\n  LABELS = {{ $labels }}";
                  };
                }
                {
                  # HostSystemdServiceCrashed can't fire on a unit that never
                  # ran, so catch a host that has quietly stopped auto-upgrading.
                  # 48h allows one missed nightly run before alerting.
                  alert = "HostAutoUpgradeStalled";
                  expr = "time() - node_systemd_timer_last_trigger_seconds{name='nixos-upgrade.timer'} > 48 * 3600";
                  for = "10m";
                  labels.severity = "warning";
                  annotations = {
                    summary = "Auto-upgrade stalled (instance {{ $labels.instance }})";
                    description = "nixos-upgrade.timer has not triggered in over 48h\n  VALUE = {{ $value }}\n  LABELS = {{ $labels }}";
                  };
                }
                {
                  alert = "UserSystemdServiceCrashed";
                  expr = "node_systemd_user_unit_state{state='failed'} == 1";
                  for = "2m";
                  labels.severity = "warning";
                  annotations = {
                    summary = "User systemd service crashed (instance {{ $labels.instance }})";
                    description = "User systemd service {{ $labels.name }} crashed for firecat53\n  VALUE = {{ $value }}\n  LABELS = {{ $labels }}";
                  };
                }
                {
                  alert = "HostOutOfMemory";
                  expr = "node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes * 100 < 5";
                  for = "5m";
                  labels.severity = "warning";
                  annotations = {
                    summary = "Host out of memory (instance {{ $labels.instance }})";
                    description = "Node memory is filling up (< 5% left)\n  VALUE = {{ $value }}\n  LABELS = {{ $labels }}";
                  };
                }
                {
                  alert = "HostOutOfDiskSpace";
                  expr = "(node_filesystem_avail_bytes * 100) / node_filesystem_size_bytes < 10 and ON (instance, device, mountpoint) node_filesystem_readonly == 0";
                  for = "5m";
                  labels.severity = "warning";
                  annotations = {
                    summary = "Host out of disk space (instance {{ $labels.instance }})";
                    description = "Disk is almost full (< 10% left)\n  VALUE = {{ $value }}\n  LABELS = {{ $labels }}";
                  };
                }
                {
                  alert = "HostDiskWillFillIn24Hours";
                  expr = "(node_filesystem_avail_bytes * 100) / node_filesystem_size_bytes < 10 and ON (instance, device, mountpoint) predict_linear(node_filesystem_avail_bytes{fstype!~'tmpfs'}[1h], 24 * 3600) < 0 and ON (instance, device, mountpoint) node_filesystem_readonly == 0";
                  for = "5m";
                  labels.severity = "warning";
                  annotations = {
                    summary = "Host disk will fill in 24 hours (instance {{ $labels.instance }})";
                    description = "Filesystem is predicted to run out of space within the next 24 hours at current write rate\n  VALUE = {{ $value }}\n  LABELS = {{ $labels }}";
                  };
                }
                {
                  alert = "HostUnusualDiskReadLatency";
                  # Exclude dm- (encrypted volumes) and sdf (external drive) from
                  # this tolerance as they are frequently slow.
                  expr = "rate(node_disk_read_time_seconds_total{device!~'dm-.*|sdf.*'}[1m]) / rate(node_disk_reads_completed_total{device!~'dm-.*|sdf.*'}[1m]) > 0.1 and rate(node_disk_reads_completed_total{device!~'dm-.*'}[1m]) > 0";
                  for = "5m";
                  labels.severity = "warning";
                  annotations = {
                    summary = "Host unusual disk read latency (instance {{ $labels.instance }})";
                    description = "Disk latency is growing (read operations > 100ms)\n  VALUE = {{ $value }}\n  LABELS = {{ $labels }}";
                  };
                }
                {
                  alert = "HostUnusualSlowDiskReadLatency";
                  # Include only dm- (encrypted volumes) and sdf (external drive)
                  # for this tolerance as they are frequently slow.
                  expr = "rate(node_disk_read_time_seconds_total{device=~'dm-.*|sdf.*'}[1m]) / rate(node_disk_reads_completed_total{device=~'dm-.*|sdf.*'}[1m]) > 0.35 and rate(node_disk_reads_completed_total{device!~'dm-.*|sdf.*'}[1m]) > 350";
                  for = "5m";
                  labels.severity = "warning";
                  annotations = {
                    summary = "Host unusual slow disk read latency (instance {{ $labels.instance }})";
                    description = "Disk latency is growing (read operations > 100ms)\n  VALUE = {{ $value }}\n  LABELS = {{ $labels }}";
                  };
                }
                {
                  alert = "HostUnusualDiskWriteLatency";
                  # Exclude dm- (encrypted volumes) and sdf (external drive) from
                  # this tolerance as they are frequently slow.
                  expr = "rate(node_disk_write_time_seconds_total{device!~'dm-.*|sdf.*'}[1m]) / rate(node_disk_writes_completed_total{device!~'dm-.*|sdf.*'}[1m]) > 0.1 and rate(node_disk_writes_completed_total{device!~'dm-.*|sdf.*'}[1m]) > 0";
                  for = "5m";
                  labels.severity = "warning";
                  annotations = {
                    summary = "Host unusual disk write latency (instance {{ $labels.instance }})";
                    description = "Disk latency is growing (write operations > 100ms)\n  VALUE = {{ $value }}\n  LABELS = {{ $labels }}";
                  };
                }
                {
                  alert = "HostUnusualSlowDiskWriteLatency";
                  # Include only dm- (encrypted volumes) and sdf (external drive)
                  # for this tolerance as they are frequently slow.
                  expr = "rate(node_disk_write_time_seconds_total{device=~'dm-.*|sdf.*'}[1m]) / rate(node_disk_writes_completed_total{device=~'dm-.*|sdf.*'}[1m]) > 0.35 and rate(node_disk_writes_completed_total{device=~'dm-.*|sdf.*'}[1m]) > 350";
                  for = "5m";
                  labels.severity = "warning";
                  annotations = {
                    summary = "Host unusual slow disk write latency (instance {{ $labels.instance }})";
                    description = "Disk latency is growing (write operations > 100ms)\n  VALUE = {{ $value }}\n  LABELS = {{ $labels }}";
                  };
                }
                {
                  alert = "HostHighCpuLoad";
                  expr = "node_load5 / count without (cpu, mode) (node_cpu_seconds_total{mode='idle'}) > 2";
                  for = "10m";
                  labels.severity = "warning";
                  annotations = {
                    summary = "Host under high load (instance {{ $labels.instance }})";
                    description = "5m load average is {{ humanize $value }}x the CPU core count on {{ $labels.instance }}.";
                  };
                }
              ];
            }
          ];
        })
      ];

      # Alertmanager Configuration
      alertmanager = {
        enable = true;

        listenAddress = "localhost";
        extraFlags = [ "--cluster.listen-address=" ];
        configuration = {
          route = {
            group_by = [ "alertname" ];
            repeat_interval = "24h";
            receiver = "default";
          };
          receivers = [
            {
              name = "default";
              email_configs = [
                {
                  to = "services@l14mx.de";
                  smarthost = "${config.my.mail.smtp.host}:${toString config.my.mail.smtp.port}";
                  from = "${config.my.mail.smtp.from_address}@${config.my.mail.smtp.from_domain}";
                  auth_username = config.my.mail.smtp.username;
                  auth_password_file = config.sops.secrets."mail/smtp/password".path;
                }
              ];
            }
          ];
        };
      };
    };

    # Traefik Proxy
    services.traefik = {
      enable = true;
      dynamicConfigOptions.http = {
        routers = {
          prometheus = {
            service = "prometheus";
            entryPoints = [ "websecure" ];
            middlewares = [ "prometheus-auth@file" ];
            rule = "Host(`${config.my.prometheus.domain}`)";
          };

          # temporarily
          alertmanager = {
            service = "alertmanager";
            entryPoints = [ "websecure" ];
            middlewares = [ "authelia@file" ];
            rule = "Host(`alerts.liamthexpl0rer.de`)";
          };
        };

        services = {
          prometheus.loadBalancer.servers = [
            { url = "http://127.0.0.1:${toString config.services.prometheus.port}"; }
          ];

          # temporarily
          alertmanager.loadBalancer.servers = [
            { url = "http://localhost:${toString config.services.prometheus.alertmanager.port}"; }
          ];
        };

        middlewares.prometheus-auth.basicAuth.usersFile =
          config.sops.secrets."monitoring/prometheus/credentials".path;
      };
    };
  };
}
