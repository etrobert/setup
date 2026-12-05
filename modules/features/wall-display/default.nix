{ self, ... }:
{
  flake.nixosModules = {
    wall-display =
      { pkgs, ... }:
      let
        inherit (self.nixosConfigurations.tower.config) ports;
      in
      {
        users.users.wall-display.isNormalUser = true;

        services.cage = {
          enable = true;
          user = "wall-display";
          program = "${pkgs.chromium}/bin/chromium --kiosk http://tower:${toString ports.wall-display}";
        };

        # Cage hooks graphical.target, which is not the default target.
        systemd.services.cage-tty1 = {
          wantedBy = [ "multi-user.target" ];
          serviceConfig.Restart = "always";
        };
        # Else a switch starts tty1's getty, which stops the kiosk.
        systemd.services."autovt@tty1".enable = false;
      };

    wall-display-server =
      {
        config,
        pkgs,
        lib,
        ...
      }:
      {
        ports.wall-display = "auto";

        systemd.services.wall-display-server = {
          wantedBy = [ "multi-user.target" ];
          environment = {
            PORT = toString config.ports.wall-display;
            CALENDARS = "${config.users.users.soft.home}/.local/share/calendars";
            CONTACTS = "${config.users.users.soft.home}/.local/share/contacts";
          };
          serviceConfig = {
            ExecStart = lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.wall-display;
            # Reads the calendars and contacts pimsync syncs into the user's home.
            User = "soft";
          };
        };

        networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ config.ports.wall-display ];
      };
  };
}
