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
          configFile =
            withDescriptions:
            pkgs.writeText "khal.conf" ''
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
              agenda_event_format = {calendar-color}{past}{cancelled}{start-end-time-style} {title}{repeat-symbol}{alarm-symbol}${lib.optionalString withDescriptions "{description-separator}{description}"}{reset}
            '';
        in
        self'.legacyPackages.wrapPackage {
          package = pkgs.khal.overrideAttrs (old: {
            # Adds a {past} placeholder that dims events which have ended.
            patches = (old.patches or [ ]) ++ lib.filesystem.listFilesRecursive ../../../patches/pimutils/khal;
          });
          # Consumes our own --descriptions flag, which khal does not know.
          run = [
            # bash
            ''
              config=${configFile false}
              if [[ ''${1-} == --descriptions || ''${1-} == -d ]]; then
                config=${configFile true}
                shift
              fi
            ''
          ];
          flags = [ ''--config "$config"'' ];
        };
    };
}
