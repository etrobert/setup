_: {
  perSystem =
    { pkgs, ... }:
    {
      packages.capture = pkgs.writers.writeNuBin "capture" {
        inheritPath = false;
      } (builtins.readFile ./capture.nu);
    };
}
