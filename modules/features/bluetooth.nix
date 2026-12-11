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

      environment.shellAliases.bt = "bluetoothctl devices | fzf --with-nth=3.. | cut -d' ' -f2 | xargs bluetoothctl connect";

      preservation.preserveAt."/persist".directories = [
        "/var/lib/bluetooth" # Paired devices.
      ];
    };
}
