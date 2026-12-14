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
        # Undocumented: spawned sessions otherwise lack the Artifact tools.
        environment.CLAUDE_CODE_BRIDGE_CHILD_ARTIFACT = "1";
        serviceConfig = {
          WorkingDirectory = "%h/work/setup/main";
          ExecStart = "${
            lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.claude-code-wrapped
          } remote-control --spawn worktree --permission-mode bypassPermissions --chrome";
          Restart = "always";
          RestartSec = 30;
        };
      };
    };
}
