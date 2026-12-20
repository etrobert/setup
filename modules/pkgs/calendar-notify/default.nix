_: {
  perSystem =
    {
      pkgs,
      lib,
      self',
      ...
    }:
    {
      packages.calendar-notify = self'.legacyPackages.wrapPackage {
        package = pkgs.writers.writePython3Bin "calendar-notify" {
          libraries = [ pkgs.python3Packages.icalendar ];
          # black wraps at 88 columns, flake8 complains past 79.
          flakeIgnore = [ "E501" ];
        } (builtins.readFile ./calendar-notify.py);
        runtimeInputs = [
          pkgs.git
          self'.packages.ntfy-wrapped
        ];
        platforms = lib.platforms.all;
      };
    };
}
