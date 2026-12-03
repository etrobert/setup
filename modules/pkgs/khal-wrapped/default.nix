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
            dateformat = %m-%d
            longdateformat = %Y-%m-%d
            datetimeformat = %m-%d %H:%M
            longdatetimeformat = %Y-%m-%d %H:%M
          '';
        in
        self'.legacyPackages.wrapPackage {
          # wrapPackage needs meta.mainProgram; NixOS/nixpkgs#595616 adds it upstream.
          package =
            lib.throwIf (pkgs.khal.meta ? mainProgram)
              "nixpkgs' khal now sets meta.mainProgram: drop this override"
              (
                pkgs.khal.overrideAttrs (old: {
                  meta = old.meta // {
                    mainProgram = "khal";
                  };
                })
              );
          flags = [ "--config ${configFile}" ];
        };
    };
}
