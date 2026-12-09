{ self, ... }:
let
  commonModule =
    { lib, ... }:
    {
      programs.ssh.extraConfig = ''
        # Only where we git push from an SSH session: a forwarded agent
        # lets root on that host sign as us for as long as we're connected.
        Host tower leod
          ForwardAgent yes

        # Only interactive use gains from shared connections; a service's would outlive its job.
        Match localuser soft
          ControlMaster auto
          ControlPersist 3600
          ControlPath ~/.ssh/ctrl-%r@%h:%p

        Host *
          ServerAliveInterval 10
          ServerAliveCountMax 3
          AddKeysToAgent yes
          # NixOS clients don't send it by default, so macOS sshd falls back to the C locale
          SendEnv LANG LC_*
          # mosh's fixed TERM=xterm-256color hides truecolor; tmux reads this instead.
          SendEnv COLORTERM
      '';

      programs.ssh.knownHosts = lib.mkMerge [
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

      services.openssh.enable = true;

      users.users.soft.openssh.authorizedKeys.keys = self.lib.sshKeys.soft;
    };
in
{
  flake.nixosModules.ssh =
    { pkgs, ... }:
    {
      imports = [ commonModule ];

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

          AcceptEnv = [ "COLORTERM" ];
        };
      };
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 22 ];

      # For SSH sessions from Ghostty, which set TERM=xterm-ghostty.
      environment.systemPackages = [ pkgs.ghostty.terminfo ];

      # ssh binds its ControlPath sockets here but won't create the directory.
      systemd.user.tmpfiles.rules = [ "d %h/.ssh 0700 - - -" ];
    };

  flake.darwinModules.ssh = _: {
    imports = [ commonModule ];

    # Keys only.
    services.openssh.extraConfig = ''
      PasswordAuthentication no
      KbdInteractiveAuthentication no

      AcceptEnv COLORTERM
    '';
  };
}
