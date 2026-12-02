_: {
  perSystem =
    { lib, pkgs, ... }:
    {
      packages.travel = pkgs.writers.writePython3Bin "travel" {
        libraries = with pkgs.python3Packages; [
          icalendar
          recurring-ical-events
        ];
        # black formats to 88 columns.
        flakeIgnore = [ "E501" ];
        makeWrapperArgs = [
          "--prefix"
          "PATH"
          ":"
          (lib.makeBinPath [ pkgs.fzf ])
        ];
      } (builtins.readFile ./travel.py);
    };
}
