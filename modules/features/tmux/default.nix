_: {
  flake =
    let
      tmuxModule =
        { pkgs, ... }:
        {
          environment = {
            # Loading it into a throwaway server fails the build on an invalid line.
            etc."tmux.conf".source = pkgs.runCommand "tmux.conf" { nativeBuildInputs = [ pkgs.tmux ]; } /* bash */ ''
              TMUX_TMPDIR=$TMPDIR tmux -f /dev/null start-server \; source-file ${./tmux.conf}
              cp ${./tmux.conf} $out
            '';
            systemPackages = [ pkgs.tmux ];

            shellAliases = {
              t = "tmux";
              tmuxn = ''tmux new-session -A -s "$(basename "$(pwd)")" -e TMUX_SESSION_PATH="$(pwd)"'';
              tcd = ''cd "$TMUX_SESSION_PATH"'';
            };
          };
        };
    in
    {
      nixosModules.tmux = tmuxModule;
      darwinModules.tmux = tmuxModule;
    };
}
