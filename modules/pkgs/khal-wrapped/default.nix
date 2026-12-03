_: {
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
          configFile = pkgs.writeText "khal.conf" ''
            [calendars]
            [[calendars]]
            path = ~/.local/share/calendars/*
            type = discover

            [default]
            default_calendar = Personal
            highlight_event_days = True
            timedelta = 7d

            [locale]
            timeformat = %H:%M
            dateformat = %d/%m
            longdateformat = %d/%m/%y
            datetimeformat = %d/%m %H:%M
            longdatetimeformat = %d/%m/%y %H:%M

            [view]
            agenda_event_format = {calendar-color}{past}{cancelled}{start-end-time-style} {title}{repeat-symbol}{alarm-symbol}{description-separator}{description}{reset}
          '';
        in
        self'.legacyPackages.wrapPackage {
          package = pkgs.khal.overrideAttrs (old: {
            # Adds a {past} placeholder that dims events which have ended.
            patches = (old.patches or [ ]) ++ [ ./past-placeholder.patch ];
            # wrapPackage needs meta.mainProgram; NixOS/nixpkgs#595616 adds it upstream.
            meta =
              lib.throwIf (old.meta ? mainProgram) "nixpkgs' khal now sets meta.mainProgram: drop this override"
                (old.meta // { mainProgram = "khal"; });
          });
          flags = [ "--config ${configFile}" ];
          postWrap = [ "wrapProgram $out/bin/ikhal --add-flags '--config ${configFile}'" ];
        };
    };
}
