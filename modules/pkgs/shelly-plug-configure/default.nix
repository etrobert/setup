_: {
  perSystem =
    { self', ... }:
    {
      packages.shelly-plug-configure =
        self'.legacyPackages.writers.writeNuBin "shelly-plug-configure" { }
          ''
            const settings_path = "${./settings.jsonc}"
            ${builtins.readFile ./shelly-plug-configure.nu}
          '';
    };
}
