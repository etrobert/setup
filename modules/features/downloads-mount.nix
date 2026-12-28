_: {
  flake.nixosModules.downloads-mount =
    { config, pkgs, ... }:
    {
      systemd.services.downloads-read-ahead = {
        description = "Raise the read-ahead of /mnt/downloads";
        wantedBy = [ "mnt-downloads.mount" ];
        after = [ "mnt-downloads.mount" ];
        path = [ pkgs.util-linux ];
        serviceConfig.Type = "oneshot";
        # The kernel's 128 KB waits one round trip per request, a fifth of what the link carries.
        script = /* bash */ ''
          echo 1024 > "/sys/class/bdi/$(mountpoint --fs-devno /mnt/downloads)/read_ahead_kb"
        '';
      };

      fileSystems."/mnt/downloads" = {
        device = "soft@51.91.29.38:/storage/data/torrents";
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
          # soft: the key the download host accepts.
          "IdentityFile=${config.age.secrets.ssh-key.path}"
        ];
      };
    };
}
