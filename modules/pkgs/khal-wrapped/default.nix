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

            [locale]
            timeformat = %H:%M
            dateformat = %d.%m.
            longdateformat = %d.%m.%Y
            datetimeformat = %d.%m. %H:%M
            longdatetimeformat = %d.%m.%Y %H:%M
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
          # Interactive mode opens $EDITOR from the caller's PATH.
          inheritPath = true;
        };
    };
}
