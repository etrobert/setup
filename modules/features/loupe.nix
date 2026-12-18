_: {
  flake.nixosModules.loupe =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.loupe ];

      xdg.mime.defaultApplications = {
        "image/avif" = "org.gnome.Loupe.desktop";
        "image/gif" = "org.gnome.Loupe.desktop";
        "image/heic" = "org.gnome.Loupe.desktop";
        "image/jpeg" = "org.gnome.Loupe.desktop";
        "image/png" = "org.gnome.Loupe.desktop";
        "image/svg+xml" = "org.gnome.Loupe.desktop";
        "image/webp" = "org.gnome.Loupe.desktop";
      };
    };
}
