{ inputs, ... }:
{
  perSystem =
    {
      lib,
      pkgs,
      self',
      ...
    }:
    {
      packages.khal-wrapped =
        let
          configobj = pkgs.formats.configobj { };
          configFile =
            withDetails:
            configobj.generate "khal.conf" {
              calendars.calendars = {
                path = "~/.local/share/calendars/*";
                type = "discover";
              };
              default = {
                default_calendar = "Personal";
                highlight_event_days = true;
                timedelta = "7d";
              };
              locale = {
                timeformat = "%H:%M";
                dateformat = "%d/%m";
                longdateformat = "%d/%m/%y";
                datetimeformat = "%d/%m %H:%M";
                longdatetimeformat = "%d/%m/%y %H:%M";
              };
              view = {
                event_view_always_visible = true;
                agenda_event_format = "{calendar-color}{past}{cancelled}{start-end-time-style}{start-end-time-separator}{title}{repeat-symbol}{alarm-symbol}${lib.optionalString withDetails "{location-separator}{location}{description-separator}{description}"}{reset}";
              };
            };
        in
        self'.legacyPackages.wrapPackage {
          package =
            assert lib.assertMsg (lib.versionOlder pkgs.python3Packages.urwid.version "4.0.13")
              "nixpkgs ships urwid ${pkgs.python3Packages.urwid.version}, which has faint text: drop khal's urwid override";
            (pkgs.khal.override {
              # Faint text, which ikhal's dimmed past events need, landed in urwid 4.0.13.
              python3Packages =
                (pkgs.python3.override {
                  packageOverrides = _: super: {
                    urwid = super.urwid.overridePythonAttrs {
                      version = "4.1.1";
                      src = pkgs.fetchFromGitHub {
                        owner = "urwid";
                        repo = "urwid";
                        tag = "4.1.1";
                        hash = "sha256-8j1jbgGDw/YAPWsJVRFH05RxOeWg5A8CIRUx5tGm0mI=";
                      };
                    };
                  };
                }).pkgs;
            }).overrideAttrs
              (old: {
                # A post-release, since setuptools-scm only accepts PEP 440 versions.
                version = "${old.version}.post${inputs.khal.lastModifiedDate}";
                src = inputs.khal;
                # Dims events which have ended, in khal list ({past}) and ikhal.
                patches = (old.patches or [ ]) ++ lib.filesystem.listFilesRecursive ../../patches/pimutils/khal;
              });
          # Consumes our own --desc flag, which khal does not know.
          run = [
            # bash
            ''
              config=${configFile false}
              args=()
              for arg in "$@"; do
                if [[ $arg == --desc ]]; then
                  config=${configFile true}
                else
                  args+=("$arg")
                fi
              done
              set -- "''${args[@]}"
            ''
          ];
          flags = [ ''--config "$config"'' ];
          # ikhal is `khal interactive`; routing it through the khal wrapper gives it the same config.
          postWrap = [
            # bash
            ''
              rm $out/bin/ikhal
              makeWrapper $out/bin/khal $out/bin/ikhal --add-flags interactive
            ''
          ];
        };
    };

  flake.nixosModules.khal =
    { self, pkgs, ... }:
    {
      environment.systemPackages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.khal-wrapped
      ];

      environment.shellAliases.cal = "khal calendar";
    };
}
