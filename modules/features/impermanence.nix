# This host wipes its root at boot; its disk layout provides /persist.
_: {
  flake.nixosModules.impermanence = _: {
    preservation = {
      enable = true;
      preserveAt."/persist" = {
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
          "/var/lib/tailscale" # The machine's tailnet identity.
          "/var/lib/systemd/timers" # Daily jobs don't rerun after every boot.
          "/var/log" # Logs from before a crash.
        ];
      };
    };

    # agenix decrypts before preservation links /etc/ssh (https://github.com/ryantm/agenix/issues/219).
    age.identityPaths = [
      "/persist/etc/ssh/ssh_host_ed25519_key"
      "/persist/etc/agenix/key.txt"
    ];

    # Fails on a bind-mounted /etc/machine-id (preservation's examples.md).
    systemd.suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];
  };
}
