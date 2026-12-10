_: {
  perSystem =
    {
      lib,
      pkgs,
      self',
      ...
    }:
    {
      packages.travel = self'.legacyPackages.writers.writeNuBin "travel" {
        runtimeInputs = [
          self'.packages.khal-wrapped
        ]
        ++ lib.optional pkgs.stdenv.hostPlatform.isLinux self'.packages.here;
      } (builtins.readFile ./travel.nu);
    };
}
