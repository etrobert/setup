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
        # A 4K scanout buffer is ~33 MB; the default 64 MB pool fits too few.
        kernelParams = [ "cma=384M" ];
      };

      networking.hostName = "pi";

      wallDisplay.url =
        let
          inherit (self.nixosConfigurations.tower.config) ports;
        in
        "http://tower:${toString ports.wall-display}";

      time.timeZone = "Europe/Berlin";

      system.stateVersion = "25.11";
    };
}
