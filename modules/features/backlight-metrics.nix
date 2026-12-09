# Screen brightness for Prometheus, through node-exporter's textfile collector.
{ self, ... }:
{
  flake.nixosModules.backlight-metrics =
    let
      directory = "/run/backlight-metrics";
    in
    {
      imports = [ self.nixosModules.node-exporter ];

      services.prometheus.exporters.node.extraFlags = [
        "--collector.textfile.directory=${directory}"
      ];

      systemd.services.backlight-metrics = {
        startAt = "minutely";
        serviceConfig = {
          Type = "oneshot";
          RuntimeDirectory = "backlight-metrics";
          RuntimeDirectoryPreserve = true;
        };
        # bash
        script = ''
          for device in /sys/class/backlight/*; do
            name=$(basename "$device")
            echo "backlight_brightness{device=\"$name\"} $(cat "$device/brightness")"
            echo "backlight_max_brightness{device=\"$name\"} $(cat "$device/max_brightness")"
          done > ${directory}/backlight.prom.tmp
          mv ${directory}/backlight.prom.tmp ${directory}/backlight.prom
        '';
      };
    };
}
