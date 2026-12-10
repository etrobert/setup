_: {
  perSystem =
    { pkgs, ... }:
    {
      packages.c411 = pkgs.writers.writeNuBin "c411" {
        runtimeInputs = [ pkgs.transmission_4 ];
        inheritPath = false;
      } (builtins.readFile ./c411.nu);
    };
}
