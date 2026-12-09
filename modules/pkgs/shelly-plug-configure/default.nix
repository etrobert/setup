_: {
  perSystem =
    { pkgs, self', ... }:
    let
      settings = pkgs.writers.writeJSON "settings.json" {
        # Power returns after an outage, so the machine behind it can boot
        Switch = {
          id = 0;
          config.initial_state = "on";
        };
        # A bump on the button must not cut power
        PLUGS_UI.config.controls."switch:0".in_mode = "detached";
        Matter.config.enable = false;
      };
    in
    {
      packages.shelly-plug-configure =
        self'.legacyPackages.writers.writeNuBin "shelly-plug-configure" { }
          ''
            const settings_path = "${settings}"
            ${builtins.readFile ./shelly-plug-configure.nu}
          '';
    };
}
