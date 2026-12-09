# Prometheus scrapes every host's exporters; Grafana reads it back.
# Reached on the tailnet as `metrics/` through tsnsrv.
{ self, ... }:
{
  flake.nixosModules.metrics =
    { config, pkgs, ... }:
    let
      nodeExporterDashboard = pkgs.fetchurl {
        url = "https://grafana.com/api/dashboards/1860/revisions/45/download";
        hash = "sha256-GExrdAnzBtp1Ul13cvcZRbEM6iOtFrXXjEaY6g6lGYY=";
      };

      # Grafana provisions from a directory, not a file.
      dashboards = pkgs.runCommand "grafana-dashboards" { } ''
        mkdir $out
        cp ${nodeExporterDashboard} $out/node-exporter-full.json
      '';

      exporters = host: self.nixosConfigurations.${host}.config.services.prometheus.exporters;
    in
    {
      ports.grafana = "auto";

      # Years of history, per the retention below.
      preservation.preserveAt."/persist".directories = [
        "/var/lib/${config.services.prometheus.stateDir}"
      ];

      services = {
        prometheus = {
          enable = true;

          # Turns the Shelly plug's JSON status into metrics.
          exporters.json = {
            enable = true;
            listenAddress = "127.0.0.1";
            configFile = pkgs.writers.writeJSON "json-exporter.json" {
              modules.default.metrics = [
                {
                  name = "shelly_power_watts";
                  path = "{.apower}";
                  valuetype = "gauge";
                }
                {
                  name = "shelly_energy_watt_hours_total";
                  path = "{.aenergy.total}";
                  valuetype = "counter";
                }
              ];
            };
          };

          # Drive wear and disk-usage trends are the point of collecting this,
          # and both move over years. ~2 GB/year at the current 2.4k series.
          retentionTime = "5y";

          scrapeConfigs = [
            {
              job_name = "node";
              static_configs = [
                {
                  # Every host importing node-exporter.
                  targets = map (host: "${host}:${toString (exporters host).node.port}") [
                    "tower"
                    "pi"
                    "leod"
                  ];
                }
              ];
            }
            {
              job_name = "smartctl";
              static_configs = [
                { targets = [ "tower:${toString (exporters "tower").smartctl.port}" ]; }
              ];
            }
            {
              job_name = "shelly";
              metrics_path = "/probe";
              params.target = [ "http://192.168.0.20/rpc/Switch.GetStatus?id=0" ];
              static_configs = [
                {
                  targets = [ "127.0.0.1:${toString config.services.prometheus.exporters.json.port}" ];
                  labels.plug = "tower";
                }
              ];
            }

            # Its own health — WAL corruption, failed compactions, on-disk
            # growth against the 5y retention above — is otherwise readable
            # only by hand off /metrics, never as history.
            {
              job_name = "prometheus";
              static_configs = [
                { targets = [ "127.0.0.1:${toString config.services.prometheus.port}" ]; }
              ];
            }
          ];
        };

        grafana = {
          enable = true;

          # Grafana 13 otherwise downloads 19 plugins (612M) at every start, Prometheus among them.
          declarativePlugins = [ pkgs.grafanaPlugins.prometheus ];

          settings = {
            plugins.preinstall_disabled = true;

            # Encrypts credentials in Grafana's DB, of which we store none. Move
            # this to agenix *before* adding any datasource that needs one:
            # rotating the key once the DB holds secrets has no supported path.
            security.secret_key = "SW2YcwTIb9zpOOhoPsMm";

            # The tailnet is the boundary.
            "auth.anonymous" = {
              enabled = true;

              # Viewer would do for dashboards, but Explore needs Editor.
              org_role = "Editor";
            };

            auth.disable_login_form = true;

            server = {
              http_port = config.ports.grafana;

              # Without this Grafana redirects to its own listen address.
              root_url = "http://metrics/";
            };
          };

          provision.dashboards.settings.providers = [
            { options.path = dashboards; }
          ];

          provision.datasources.settings.datasources = [
            {
              name = "Prometheus";
              type = "prometheus";
              url = "http://127.0.0.1:${toString config.services.prometheus.port}";
              isDefault = true;
            }
          ];
        };

        tsnsrv.services.metrics.toURL = "http://127.0.0.1:${toString config.services.grafana.settings.server.http_port}";
      };
    };
}
