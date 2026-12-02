{ inputs, ... }:
{
  flake.nixosModules.nixos-base =
    {
      self,
      lib,
      pkgs,
      config,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      inherit (self.packages.${system}) zsh-wrapped;
      harmoniaPort = self.nixosConfigurations.tower.config.ports.harmonia;

      tailscaleFlags = [
        # Let the local user drive tailscale without sudo (e.g. `tailscale file get`).
        "--operator=soft"

        # `on` jumps to ts-input ahead of nixos-fw and accepts everything on
        # tailscale0, so the interfaces.tailscale0 allow-lists never applied.
        # Taildrop is unaffected: tailscaled serves the peer API in its own
        # netstack before packets reach the tun device.
        "--netfilter-mode=nodivert"
      ];
    in
    {
      imports = with self.nixosModules; [
        # Lets any module declare what it keeps; inert until a host enables it.
        inputs.preservation.nixosModules.default
        auto-upgrade
        git
        gpu
        ntfy-failure-alerts
        ports
        tmux
      ];

      i18n.defaultLocale = "en_US.UTF-8";

      console.useXkbConfig = true; # Apply XKB options to the TTY too

      nix.settings = {
        trusted-users = [ "@wheel" ];

        # Tower also substitutes from its own cache here: the self-queries are
        # cheap localhost 404s, not worth a special case.
        substituters = [ "http://tower:${toString harmoniaPort}" ];
        trusted-public-keys = [ "tower-harmonia-1:l7mK+LLGUfKUXpHY1IA4edwlNEmjKKsJ0oOi8CWuno8=" ];
      };

      nix.gc = {
        automatic = true;
        dates = "daily";
        options = "--delete-older-than 10d";
      };

      zramSwap.enable = true;

      # resolvconf's libc_restart hook bounces nscd on every resolv.conf write to
      # flush glibc nscd's hosts cache. nsncd has no cache and glibc reloads
      # resolv.conf itself, so on a switch the hook fires once per interface and
      # trips StartLimitBurst, leaving NSS down for DynamicUser services.
      # Drop once nixpkgs gates the hook on !enableNsncd.
      networking.resolvconf.extraConfig = "libc_restart=''";
      assertions = [
        {
          assertion =
            lib.hasInfix "libc_restart='/run/current-system"
              config.environment.etc."resolvconf.conf".text;
          message = "nixpkgs no longer restarts nscd from resolvconf — drop the libc_restart override in modules/profiles/nixos-base.nix";
        }
      ];

      systemd = {
        # systemd-oomd runs by default but acts only on cgroups marked with
        # ManagedOOM* properties — without these flags it monitors nothing.
        oomd = {
          enableRootSlice = true;
          enableSystemSlice = true;
          enableUserSlices = true;
        };

        # nsncd hands connections to workers over a zero-capacity rendezvous channel,
        # so worker_count is the hard concurrency limit — request 9 blocks the acceptor
        # outright. With the default 8, a brief DNS stall (tailscale rewriting resolver
        # config on a link change) parks every worker on a hosts lookup, the acceptor
        # misses NSNCD_HANDOFF_TIMEOUT and nsncd exits by design. That takes NSS down
        # with it, so DynamicUser services starting in the gap fail to resolve their own
        # user. 32 matches the highest value used in the wild; the timeout is left alone
        # since it governs the reaction, not the starvation.
        services.nscd.environment.NSNCD_WORKER_COUNT = "32";

        # Shorten how long the user systemd manager waits for an unresponsive
        # user-session process to exit on SIGTERM before SIGKILL (default 90s).
        # Motivating case: claude-code's background daemon and its bg-spare PTY
        # hosts don't exit promptly on SIGTERM, so a tmux pane running claude
        # would stall poweroff for the full 90s. This is general workstation
        # policy, not a claude-specific patch — system units keep the 90s default
        # (databases/VMs that need a long graceful flush live there), and any user
        # unit that genuinely needs longer overrides TimeoutStopSec itself.
        user.settings.Manager = {
          DefaultTimeoutStopSec = "15s";
        };
      };

      services = {
        # Right Alt as a Compose key, so e.g. RAlt e ' types é. niri inherits
        # this via locale1 (its xkb block is empty). terminate:ctrl_alt_bksp is
        # the NixOS default, kept here since setting this replaces it.
        xserver.xkb.options = "terminate:ctrl_alt_bksp,compose:ralt";

        tailscale = {
          enable = true;
          authKeyFile = config.age.secrets.tailscale-authkey.path;
          extraSetFlags = tailscaleFlags;

          # `tailscale up` resets every non-default pref it does not mention, so
          # re-auth aborts unless the flags set above are repeated here.
          extraUpFlags = tailscaleFlags;
        };

        # Pinned rather than left to stateVersion; a major bump needs a manual pg_upgrade on hosts with data.
        postgresql.package = pkgs.postgresql_18;
      };

      services.openssh = {
        # openFirewall defaults true, which opens 22 on every interface.
        openFirewall = false;

        # Only the key ssh_known_hosts pins; the default adds RSA and ML-DSA keys.
        hostKeys = [
          {
            path = "/etc/ssh/ssh_host_ed25519_key";
            type = "ed25519";
          }
        ];

        # Keys only. Both default to true; the second is PAM's password prompt
        # through keyboard-interactive.
        settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
        };
      };
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 22 ];

      environment.shells = [ zsh-wrapped ];

      security.sudo.wheelNeedsPassword = false;

      # Otherwise a failed mount enters emergency mode, which stops sshd and the network.
      systemd.enableEmergencyMode = false;

      preservation.preserveAt."/persist" = {
        files = [
          {
            file = "/etc/machine-id"; # One identity for the journal and DHCP.
            inInitrd = true;
          }
          {
            file = "/etc/ssh/ssh_host_ed25519_key"; # Pinned in ssh_known_hosts.
            # A bind mount would reset the key to mode 0644, which sshd rejects.
            how = "symlink";
          }
        ];
        directories = [
          {
            directory = "/var/lib/nixos"; # Users keep their uid and gid.
            inInitrd = true;
          }
          {
            directory = "/var/lib/tailscale"; # The machine's tailnet identity.
            mode = "0700";
          }
          "/var/lib/systemd/timers" # Daily jobs don't rerun after every boot.
          "/var/log" # Logs from before a crash.
        ];
      };

      # Fails on a bind-mounted /etc/machine-id (preservation's examples.md).
      systemd.suppressedSystemUnits = lib.mkIf config.preservation.enable [
        "systemd-machine-id-commit.service"
      ];

      # ssh binds its ControlPath sockets here but won't create the directory.
      systemd.user.tmpfiles.rules = [ "d %h/.ssh 0700 - - -" ];

      # npm never prunes its cache; a big install fills a RAM-backed home.
      environment.sessionVariables.npm_config_cache = "$HOME/.cache/npm";

      users = {
        mutableUsers = false;

        users.soft = {
          isNormalUser = true;
          description = "Etienne";

          # Without this, logging out kills every running tmux session.
          linger = true;

          extraGroups = [
            "networkmanager"
            "wheel"
          ];
          hashedPasswordFile = config.age.secrets.soft-password.path;
          shell = lib.getExe zsh-wrapped;
        };

        # soft already has passwordless sudo; this unlocks console rescue shells
        users.root.hashedPasswordFile = config.age.secrets.soft-password.path;
      };

      age.secrets.soft-password = {
        file = ../../secrets/soft-password.age;
      };

      programs.nh.enable = true;
    };
}
