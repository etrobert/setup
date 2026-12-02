{ self, ... }:

{
  flake.nixosModules.pi-configuration =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.ghostty.terminfo ];

      imports = [
        self.nixosModules.pi-hardware
      ];

      # Use the extlinux boot loader. (NixOS wants to enable GRUB by default)
      boot = {
        loader.grub.enable = false;
        # Enables the generation of /boot/extlinux/extlinux.conf
        loader.generic-extlinux-compatible.enable = true;
      };

      networking.hostName = "pi";

      time.timeZone = "Europe/Berlin";

      system.stateVersion = "25.11";
    };
}
