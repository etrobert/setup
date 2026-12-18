_: {
  flake = {
    nixosModules.signal =
      { pkgs, ... }:
      {
        environment.systemPackages = [ pkgs.signal-desktop ];

        xdg.mime.defaultApplications = {
          "x-scheme-handler/sgnl" = "signal.desktop";
          "x-scheme-handler/signalcaptcha" = "signal.desktop";
        };

        # Re-linking drops this device's message history.
        preservation.preserveAt."/persist".users.soft.directories = [ ".config/Signal" ];
      };

    darwinModules.signal =
      { pkgs, ... }:
      {
        environment.systemPackages = [ pkgs.signal-desktop ];
      };
  };
}
