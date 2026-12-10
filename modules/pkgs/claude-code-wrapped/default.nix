_: {
  perSystem =
    {
      pkgs,
      self',
      inputs',
      ...
    }:
    let
      # Latest Claude Code, ahead of nixpkgs' cadence (see flake.nix input).
      # Minimal variant: the full one bundles gh, which our wrapper does not
      # need (it manages PATH and ships its own gitconfig-bot).
      claude-code = inputs'.nix-claude-code.packages.claude-minimal;

      statuslineScript = pkgs.callPackage ./_scripts/claude-plan-usage.nix { };
      formatFileScript = pkgs.callPackage ./_scripts/format-file.nix { };
      rateLimitNotifyScript = pkgs.callPackage ./_scripts/claude-rate-limit-notify.nix {
        ntfy-sh = self'.packages.ntfy-wrapped;
      };
      sessionHostScript = pkgs.callPackage ./_scripts/claude-session-host.nix { };
      trustWorktreeScript = pkgs.callPackage ./_scripts/claude-trust-worktree.nix { };
      urlSpaceScript = pkgs.writers.writeNuBin "claude-url-space" {
        runtimeInputs = [ pkgs.coreutils ];
        inheritPath = false;
      } (builtins.readFile ./_scripts/claude-url-space.nu);
    in
    {
      packages.claude-code-wrapped = self'.legacyPackages.wrapPackage {
        package = claude-code;
        env = {
          CLAUDE_CODE_NO_FLICKER = "1";
          # Env rather than settings.json: covers dispatch's own CLAUDE_CONFIG_DIR.
          CLAUDE_CODE_DISABLE_AUTO_MEMORY = "1";
          # The Bash tool otherwise runs the login shell, zsh, which breaks the bash Claude writes.
          CLAUDE_CODE_SHELL = "${pkgs.bash}/bin/bash";
          # A pipeline's failure must not hide behind its last command, e.g. `gh pr checks --watch | tail`.
          BASH_ENV = "${pkgs.writeText "bash-env" "set -o pipefail"}";
        };
        inheritPath = true;
        # Read-only store path: Claude Code loads a --plugin-dir plugin without
        # writing to it, so no marketplace install (gitignored cache) is needed.
        flags = [
          # Remote MCP servers, carried as plugins rather than --mcp-config, whose
          # variadic argument would swallow the user's own arguments when the
          # wrapper prepends it.
          "--plugin-dir ${./railway-mcp-plugin}"
          "--plugin-dir ${./linear-mcp-plugin}"
        ];
        run = [
          # Mutable path, not a store copy: Claude writes runtime state (sessions,
          # credentials, project data) into CLAUDE_CONFIG_DIR, so it can't be read-only.
          # An ambient value wins, so CI can point at its own checkout of this config.
          ''export CLAUDE_CONFIG_DIR="''${CLAUDE_CONFIG_DIR:-$HOME/work/setup/main/modules/pkgs/claude-code-wrapped/config}"''
          (pkgs.lib.getExe trustWorktreeScript)
        ];
        runtimeInputs = [
          statuslineScript
          formatFileScript
          urlSpaceScript
          rateLimitNotifyScript
          sessionHostScript
          self'.packages.hass-cli-wrapped
          self'.packages.git-wrapped
        ]
        ++ (with pkgs; [
          coreutils
          nix
          # Voice input (hold space) records via SoX's `rec`. Its bundled native
          # audio-capture module needs libasound.so.2, which isn't in this closure,
          # so it falls back to `rec`/`arecord` on PATH — neither of which we'd
          # otherwise provide.
          sox
        ]);
      };
    };
}
