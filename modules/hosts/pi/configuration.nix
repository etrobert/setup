{ self, ... }:

{
  flake.nixosModules.pi-configuration =
    { lib, pkgs, ... }:
    {
      imports = [
        self.nixosModules.pi-hardware
      ];

      # pi stays up when tower hangs, so it holds the hard restart
      environment.systemPackages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.restart-tower ];

      # Use the extlinux boot loader. (NixOS wants to enable GRUB by default)
      boot = {
        loader.grub.enable = false;
        # Enables the generation of /boot/extlinux/extlinux.conf
        loader.generic-extlinux-compatible.enable = true;
        # A 4K scanout buffer is ~33 MB; the default 64 MB pool fits too few.
        kernelParams = [ "cma=384M" ];
      };

      # Checking every new file for duplicates is slow on the SD card.
      nix.settings.auto-optimise-store = lib.mkForce false;

      networking.hostName = "pi";

      time.timeZone = "Europe/Berlin";

      system.stateVersion = "25.11";
    };
}
