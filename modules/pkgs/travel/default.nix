_: {
  perSystem =
    {
      lib,
      pkgs,
      self',
      ...
    }:
    {
      packages.travel = pkgs.writers.writeNuBin "travel" {
        runtimeInputs = [
          self'.packages.khal-wrapped
        ]
        ++ lib.optional pkgs.stdenv.hostPlatform.isLinux self'.packages.here;
        inheritPath = false;
      } (builtins.readFile ./travel.nu);
    };
}
