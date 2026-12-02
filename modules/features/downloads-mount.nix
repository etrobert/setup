_: {
  flake.nixosModules.downloads-mount = _: {
    fileSystems."/mnt/downloads" = {
      device = "soft@51.91.29.38:/storage/downloads";
      fsType = "sshfs";
      options = [
        # Mounted on first access, so a boot never waits on the link.
        "x-systemd.automount"
        "_netdev"
        # Radarr and beets run as their own users.
        "allow_other"
        # Imports copy out; nothing here deletes the download host's files.
        "ro"
        "reconnect"
        "ServerAliveInterval=15"
        # The shared connection would outlive the unmount and hold up shutdown.
        "ControlPath=none"
        # soft: the key the download host accepts.
        "IdentityFile=/home/soft/.ssh/id_ed25519"
      ];
    };
  };
}
