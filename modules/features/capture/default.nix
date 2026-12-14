{ self, ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      packages.capture = pkgs.writers.writeNuBin "capture" {
        inheritPath = false;
      } (builtins.readFile ./capture.nu);
    };

  flake.nixosModules.capture =
    { pkgs, ... }:
    {
      environment.systemPackages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.capture ];

      preservation.preserveAt."/persist".directories = [
        {
          directory = "/var/lib/capture";
          user = "soft";
          group = "users";
        }
      ];
    };
}
