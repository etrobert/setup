_: {
  flake = rec {
    nixosModules.base =
      {
        self,
        pkgs,
        lib,
        ...
      }:
      let
        homeDir = if pkgs.stdenv.hostPlatform.isDarwin then "/Users/soft" else "/home/soft";

        # Sockets are runtime state; macOS has no /run/user.
        controlDir = if pkgs.stdenv.hostPlatform.isDarwin then "~/.ssh" else "/run/user/%i";

        prettierrc = pkgs.writeText "prettierrc.json" (builtins.toJSON { proseWrap = "always"; });
      in
      {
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

        age.secrets.tailscale-authkey.file = ../../secrets/tailscale-authkey.age;

        programs = {
          ssh.extraConfig = ''
            # Only where we git push from an SSH session: a forwarded agent
            # lets root on that host sign as us for as long as we're connected.
            Host tower leod
              ForwardAgent yes

            Host *
              ServerAliveInterval 10
              ServerAliveCountMax 3
              AddKeysToAgent yes
              # NixOS clients don't send it by default, so macOS sshd falls back to the C locale
              SendEnv LANG LC_*

            # root has no /run/user/0 outside a login session.
            Match localuser soft
              ControlMaster auto
              ControlPersist 3600
              ControlPath ${controlDir}/ctrl-%r@%h:%p
          '';

          ssh.knownHosts = lib.mkMerge [
            (lib.mapAttrs (name: publicKey: {
              inherit publicKey;
              hostNames = [ name ];
            }) (import ../../secrets/host-keys.nix))
            {
              # Reached by address, not by tailnet name.
              daddy.hostNames = [ "51.91.29.38" ];
              "github.com".publicKey =
                "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
            }
          ];

          zsh = {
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
        };

        services.openssh.enable = true;

        users.users.soft.openssh.authorizedKeys.keys = self.lib.sshKeys.soft;

        # postActivation, not a custom name: nix-darwin only runs activation
        # scripts from a fixed list. Short flags for BSD ln.
        system.activationScripts.postActivation.text = "ln -sf ${prettierrc} ${homeDir}/.prettierrc";
      };

    darwinModules.base = nixosModules.base;
  };
}
