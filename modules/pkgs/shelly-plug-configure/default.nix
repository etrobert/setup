_: {
  perSystem =
    { self', ... }:
    {
      packages.shelly-plug-configure =
        self'.legacyPackages.writers.writeNuBin "shelly-plug-configure" { }
          (builtins.readFile ./shelly-plug-configure.nu);
    };
}
