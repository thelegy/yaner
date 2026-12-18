{ wat, ... }:
{
  flake.nixosModules.monitoring = wat.mkModule [ "monitoring" ] (
    { cfg, lib, ... }:

    {
      namespaceOptions = {
        remoteWriteUrl = lib.mkOption {
          type = lib.types.str;
          default = "https://prometheus.0jb.de/api/v1/write";
        };
        lokiUrl = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = "https://loki.0jb.de/loki/api/v1/push";
        };
      };

      config = {
        services.alloy = {
          enable = true;
          configPath = "/etc/alloy";
        };

        # Keep the tunnel up while Alloy flushes telemetry on shutdown.
        systemd.services.alloy.after = [ "tailscaled.service" ];

        wat.thelegy.backup.extraExcludes = [
          "var/lib/private/alloy"
        ];

        environment.etc."alloy/config.alloy".text = ''
          prometheus.remote_write "default" {
            endpoint {
              url = "${cfg.remoteWriteUrl}"
            }
          }

          prometheus.relabel "default" {
            rule {
              target_label = "instance"
              replacement  = constants.hostname
            }
            forward_to = [prometheus.remote_write.default.receiver]
          }

          loki.write "default" {
            endpoint {
              url = "${cfg.lokiUrl}"
            }
          }

          loki.relabel "journal" {
            forward_to = [loki.write.default.receiver]
            rule {
              source_labels = ["__journal__priority"]
              target_label  = "priority"
            }
            rule {
              source_labels = ["__journal__systemd_slice"]
              target_label  = "slice"
            }
            rule {
              source_labels = ["__journal_syslog_facility"]
              target_label  = "syslogFacility"
            }
            rule {
              source_labels = ["__journal_syslog_identifier"]
              target_label  = "syslogIdentifier"
            }
            rule {
              source_labels = ["__journal__uid"]
              target_label  = "uid"
            }
            rule {
              source_labels = ["__journal__systemd_unit"]
              target_label  = "unit"
            }
          }

          loki.source.journal "journal" {
            forward_to = [loki.relabel.journal.receiver]
            labels = {
              job = "journal",
              job = sys.env("HOSTNAME"),
            }
            max_age = "12h"
          }
        '';

        environment.etc."alloy/self-exporter.alloy".text = ''
          prometheus.exporter.self "self" {
          }

          prometheus.scrape "self" {
            targets = prometheus.exporter.self.self.targets
            forward_to = [prometheus.remote_write.default.receiver]
          }
        '';

        environment.etc."alloy/unix-exporter.alloy".text = ''
          prometheus.exporter.unix "self" {
            enable_collectors = [
              "systemd",
            ]
          }

          prometheus.scrape "unix" {
            targets = prometheus.exporter.unix.self.targets
            forward_to = [prometheus.remote_write.default.receiver]
            scrape_interval = "5s"
            scrape_timeout = "5s"
          }
        '';
      };
    }

  );
}
