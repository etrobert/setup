_: {
  perSystem =
    { pkgs, self', ... }:
    let
      calendar-notify = pkgs.writers.writePython3Bin "calendar-notify" {
        libraries = [ pkgs.python3Packages.icalendar ];
        # black wraps at 88 columns, flake8 complains past 79.
        flakeIgnore = [ "E501" ];
      } (builtins.readFile ./calendar-notify.py);
    in
    {
      packages.calendar-notify = self'.legacyPackages.wrapPackage {
        package = calendar-notify;
        runtimeInputs = [
          pkgs.git
          self'.packages.ntfy-wrapped
        ];
      };

      checks.calendar-notify = pkgs.runCommand "calendar-notify-check" {
        nativeBuildInputs = [
          calendar-notify
          pkgs.git
          (pkgs.writeShellScriptBin "ntfy" ''printf '%s\n' "''${@: -3:1}" "''${@: -1}"'')
        ];
      } "bash ${./test.sh} && touch $out";
    };
}
