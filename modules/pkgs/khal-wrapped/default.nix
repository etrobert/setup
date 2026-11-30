_: {
  perSystem =
    { pkgs, self', ... }:
    {
      packages.khal-wrapped =
        let
          configFile = pkgs.writeText "khal.conf" ''
            [calendars]
            [[calendars]]
            path = ~/.local/share/calendars/*
            type = discover

            [default]
            # The calendar the iPhone created on Radicale; `khal new` refuses to guess.
            default_calendar = Calendar

            [locale]
            timeformat = %H:%M
            dateformat = %d.%m.
            longdateformat = %d.%m.%Y
            datetimeformat = %d.%m. %H:%M
            longdatetimeformat = %d.%m.%Y %H:%M
          '';
        in
        self'.legacyPackages.wrapPackage {
          # nixpkgs' khal sets no meta.mainProgram, which wrapPackage needs.
          package = pkgs.khal.overrideAttrs (old: {
            meta = old.meta // {
              mainProgram = "khal";
            };
          });
          flags = [ "--config ${configFile}" ];
          # Interactive mode opens $EDITOR from the caller's PATH.
          inheritPath = true;
        };
    };
}
