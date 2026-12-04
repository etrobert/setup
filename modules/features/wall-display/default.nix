{ self, ... }:
{
  perSystem =
    { self', ... }:
    {
      packages.wall-display-server = self'.legacyPackages.writers.writeTsBin "wall-display-server" { } (
        builtins.readFile ./wall-display-server.ts
      );
    };

  flake.nixosModules = {
    wall-display =
      {
        config,
        pkgs,
        lib,
        ...
      }:
      {
        options.wallDisplay.url = lib.mkOption {
          type = lib.types.str;
          description = "URL of the page the kiosk shows.";
        };

        config = {
          users.users.wall-display.isNormalUser = true;

          services.cage = {
            enable = true;
            user = "wall-display";
            program = "${pkgs.chromium}/bin/chromium --kiosk ${config.wallDisplay.url}";
          };

          # Cage hooks graphical.target, which is not the default target.
          systemd.services.cage-tty1 = {
            wantedBy = [ "multi-user.target" ];
            serviceConfig.Restart = "always";
          };
        };
      };

    wall-display-server =
      {
        config,
        pkgs,
        lib,
        ...
      }:
      let
        meteocons = pkgs.fetchzip {
          url = "https://registry.npmjs.org/@meteocons/svg-static/-/svg-static-0.1.0.tgz";
          hash = "sha256-99uEze/XTLMsHJzpYAG7QiQ0Nbuv8qMP5giTWvjOcns=";
        };
      in
      {
        ports.wall-display = "auto";

        systemd.services.wall-display-server = {
          wantedBy = [ "multi-user.target" ];
          environment = {
            PORT = toString config.ports.wall-display;
            ICONS = "${meteocons}/fill";
            FONT = "${pkgs.inter}/share/fonts/truetype/InterVariable.ttf";
          };
          serviceConfig = {
            ExecStart = lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.wall-display-server;
            DynamicUser = true;
          };
        };

        networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ config.ports.wall-display ];
      };
  };
}
