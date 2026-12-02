{ self, ... }:
{
  flake.nixosModules.bluetooth =
    { pkgs, ... }:
    {
      hardware.bluetooth = {
        enable = true;
        powerOnBoot = true;
      };

      environment.systemPackages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.check-bt-profile
      ];

      preservation.preserveAt."/persist".directories = [
        {
          directory = "/var/lib/bluetooth"; # Paired devices.
          mode = "0700";
        }
      ];
    };
}
