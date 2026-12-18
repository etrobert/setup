_: {
  flake = {
    nixosModules.signal =
      { pkgs, ... }:
      {
        defaultApps = [ pkgs.signal-desktop ];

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
