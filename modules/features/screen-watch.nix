{ self, ... }:
{
  flake.nixosModules.screen-watch =
    { pkgs, lib, ... }:
    {
      systemd.user.services.screen-watch = {
        description = "Notify when a template image shows up in a window";
        after = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        wantedBy = [ "graphical-session.target" ];

        serviceConfig = {
          ExecStart = lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.screen-watch;
          Restart = "on-failure";
          RestartSec = 10;
        };
      };

      # Templates to watch for; kept out of this public repo.
      preservation.preserveAt."/persist".users.soft.directories = [ ".config/screen-watch" ];
    };
}
