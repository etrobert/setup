_: {
  perSystem =
    { self', ... }:
    {
      packages.travel = self'.legacyPackages.writers.writeNuBin "travel" {
        runtimeInputs = [ self'.packages.khal-wrapped ];
      } (builtins.readFile ./travel.nu);
    };
}
