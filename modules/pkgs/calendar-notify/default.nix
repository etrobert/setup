{ self, ... }:
{
  perSystem =
    {
      pkgs,
      lib,
      self',
      ...
    }:
    let
      calendar-notify = pkgs.writers.writePython3Bin "calendar-notify" {
        libraries = [ pkgs.python3Packages.icalendar ];
        # black wraps at 88 columns, flake8 complains past 79.
        flakeIgnore = [ "E501" ];
      } (builtins.readFile ./calendar-notify.py);

      test = pkgs.writeShellApplication {
        name = "calendar-notify-test";
        inheritPath = false;
        runtimeInputs = [
          calendar-notify
          pkgs.coreutils
          pkgs.diffutils
          pkgs.git
          (pkgs.writeShellScriptBin "ntfy" ''printf '%s\n' "''${@: -3:1}" "''${@: -1}"'')
        ];
        text = builtins.readFile ./test.sh;
      };
    in
    {
      packages.calendar-notify = self'.legacyPackages.wrapPackage {
        package = calendar-notify;
        runtimeInputs = [
          pkgs.git
          self'.packages.ntfy-wrapped
        ];
        env.NTFY_TOPIC = "${self.lib.ntfyUrl}/famille";
        # Runs inside Radicale's service, whose user cannot read the login ntfy-wrapped uses.
        run = [
          ''NTFY_USER="soft:$(< "$CREDENTIALS_DIRECTORY/ntfy-password")"''
          "export NTFY_USER"
        ];
      };

      checks.calendar-notify =
        pkgs.runCommand "calendar-notify-check" { }
          "${lib.getExe test} && touch $out";
    };
}
