_: {
  flake.nixosModules.desktop-portal =
    { pkgs, lib, ... }:
    {
      xdg.portal = {
        # https://github.com/flatpak/xdg-desktop-portal/issues/472
        package = pkgs.xdg-desktop-portal.overrideAttrs (old: {
          patches =
            (old.patches or [ ]) ++ lib.filesystem.listFilesRecursive ../../patches/flatpak/xdg-desktop-portal;
        });

        # Opens links from FHS sandboxes, which cannot see the host's mimeapps.list.
        xdgOpenUsePortal = true;
      };
    };
}
