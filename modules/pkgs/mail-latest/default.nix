_: {
  perSystem =
    { pkgs, self', ... }:
    {
      packages.mail-latest = pkgs.writers.writeNuBin "mail-latest" {
        inheritPath = false;
        runtimeInputs = [
          self'.packages.himalaya-wrapped
          pkgs.w3m
        ];
      } (builtins.readFile ./mail-latest.nu);
    };
}
