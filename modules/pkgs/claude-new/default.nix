_: {
  perSystem =
    { pkgs, self', ... }:
    {
      packages.claude-new = pkgs.writers.writeNuBin "claude-new" {
        runtimeInputs = with self'.packages; [
          git-wrapped
          git-worktree-add
          neovim-wrapped
          pkgs.curl
          pkgs.tmux
        ];
      } (builtins.readFile ./claude-new.nu);
    };
}
