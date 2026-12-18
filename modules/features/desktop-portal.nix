{ self, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    {
      packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        # https://github.com/flatpak/xdg-desktop-portal/issues/472
        xdg-desktop-portal-patched = pkgs.xdg-desktop-portal.overrideAttrs (old: {
          patches =
            (old.patches or [ ]) ++ lib.filesystem.listFilesRecursive ../../patches/flatpak/xdg-desktop-portal;
        });
      };
    };

  flake.nixosModules.desktop-portal =
    { pkgs, ... }:
    {
      xdg.portal = {
        package = self.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-patched;

        # Opens links from FHS sandboxes, which cannot see the host's mimeapps.list.
        xdgOpenUsePortal = true;
      };
    };
}
