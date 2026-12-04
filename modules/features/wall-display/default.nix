{
  flake.nixosModules.wall-display =
    { pkgs, ... }:
    {
      users.users.wall-display.isNormalUser = true;

      services.cage = {
        enable = true;
        user = "wall-display";
        program = "${pkgs.chromium}/bin/chromium --kiosk file://${./index.html}";
      };

      # Cage hooks graphical.target, which is not the default target.
      systemd.services.cage-tty1 = {
        wantedBy = [ "multi-user.target" ];
        serviceConfig.Restart = "always";
      };
    };
}
