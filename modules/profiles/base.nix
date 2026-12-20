{ inputs, ... }:
{
  flake = rec {
    nixosModules.base =
      {
        self,
        _class,
        pkgs,
        lib,
        ...
      }:
      let
        homeDir = if pkgs.stdenv.hostPlatform.isDarwin then "/Users/soft" else "/home/soft";

        prettierrc = pkgs.writeText "prettierrc.json" (builtins.toJSON { proseWrap = "always"; });
      in
      {
        imports = with self."${_class}Modules"; [
          inputs.agenix."${_class}Modules".default
          git
          mosh
          ssh
          tailscale
          tmux
        ];

        # For ntfy-wrapped.
        age.secrets.ntfy-password = {
          file = ../../secrets/ntfy-password.age;
          owner = "soft";
        };

        nix.settings = {
          experimental-features = [
            "nix-command"
            "flakes"
          ];
          extra-substituters = [
            "https://nix-community.cachix.org"
          ];
          extra-trusted-public-keys = [
            "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          ];
          auto-optimise-store = true;
          download-buffer-size = 134217728; # 128 MiB
        };

        environment.systemPackages =
          (with self.packages.${pkgs.stdenv.hostPlatform.system}; [
            atuin-wrapped
            bash-wrapped
            fzf-wrapped
            git-worktree-add
            ntfy-wrapped
            nushell-wrapped
            send-file
            tmux-sessionizer
            switch
          ])
          ++ (with pkgs; [
            bat
            coreutils
            dnsutils # dig, nslookup
            entr
            eza
            fd
            gnugrep # darwin would otherwise fall through to BSD /usr/bin/grep
            htop
            jq
            magic-wormhole
            ripgrep
            wget
            zoxide

            # Backs the EDITOR below on every host. lowPrio so workstations'
            # neovim-wrapped, which also ships bin/nvim, wins the collision.
            (lib.lowPrio neovim)
          ]);

        # Set EDITOR via environment.variables (not zsh's login-only .zprofile)
        # so it applies to non-login shells too, e.g. shells spawned by ghostty.
        # Sourced by /etc/zshenv on both NixOS and nix-darwin, and overrides the
        # nixpkgs `mkDefault "nano"`. See issue #227.
        # Absolute, so wrappers that clear PATH still find it.
        environment.variables.EDITOR = "/run/current-system/sw/bin/nvim";

        programs.zsh = {
          enable = true;
          # Disable system compinit; we call compinit -u in .zshrc to skip
          # insecure directory warnings caused by Nix store paths.
          enableGlobalCompInit = false;

          # Keep in sync with modules/pkgs/zsh-wrapped/zshrc: a shell that
          # never reaches $ZDOTDIR/.zshrc would otherwise trim ~/.zsh_history
          # to the 2000 default.
          histSize = 999999999;

          # Same hazard, worse outcome: /etc/zshrc sets SHARE_HISTORY, so any
          # such shell rewrites ~/.zsh_history on exit — without
          # EXTENDED_HISTORY that rewrite drops every timestamp.
          interactiveShellInit = "setopt EXTENDED_HISTORY";
        };

        # postActivation, not a custom name: nix-darwin only runs activation
        # scripts from a fixed list. Short flags for BSD ln.
        system.activationScripts.postActivation.text = "ln -sf ${prettierrc} ${homeDir}/.prettierrc";
      };

    darwinModules.base = nixosModules.base;
  };
}
