{
  flake.nixosModules.wall-display =
    { pkgs, ... }:
    {
      users.users.wall-display.isNormalUser = true;

      services.cage = {
        enable = true;
        user = "wall-display";
        # No keyboard or mouse is attached.
        environment.WLR_LIBINPUT_NO_DEVICES = "1";
        program = "${pkgs.chromium}/bin/chromium --kiosk --no-first-run --ozone-platform=wayland file://${./index.html}";
      };

      # Cage hooks graphical.target, which is not the default target.
      systemd.services.cage-tty1 = {
        wantedBy = [ "multi-user.target" ];
        serviceConfig.Restart = "always";
      };
    };
}
