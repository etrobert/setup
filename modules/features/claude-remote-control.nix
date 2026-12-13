{ self, ... }:
{
  flake.nixosModules.claude-remote-control =
    { pkgs, lib, ... }:
    {
      systemd.user.services.claude-remote-control = {
        description = "Claude Code Remote Control server, for sessions from the Claude app";
        wantedBy = [ "default.target" ];
        unitConfig.ConditionUser = "!@system";
        # A user unit's default PATH lacks the system profile, which sessions need.
        path = [
          "/run/wrappers"
          "/run/current-system/sw"
        ];
        serviceConfig = {
          WorkingDirectory = "%h/work/setup/main";
          ExecStart = "${
            lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.claude-code-wrapped
          } remote-control --spawn worktree --permission-mode bypassPermissions";
          Restart = "always";
          RestartSec = 30;
        };
      };
    };
}
