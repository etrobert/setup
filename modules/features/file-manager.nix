_: {
  flake.nixosModules.file-manager =
    { pkgs, ... }:
    {
      # Nautilus's sidebar: the gvfs-daemon backends (smb://, sftp://,
      # trash://), the volume monitors that surface USB drives and phones,
      # and gvfs-metadata, which stores per-file emblems and sort order.
      services.gvfs.enable = true;

      defaultApps = [ pkgs.nautilus ];

      # Nautilus thumbnails come from gnome-desktop's factory, which runs the
      # .thumbnailer programs it finds on XDG_DATA_DIRS. niri has no desktop
      # environment to supply them, so each format needs its provider here.
      environment.systemPackages = with pkgs; [
        ffmpegthumbnailer # video
        gdk-pixbuf # raster images
        librsvg # svg
      ];
    };
}
