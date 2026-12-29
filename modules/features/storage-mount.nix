_: {
  flake.nixosModules.storage-mount =
    { config, pkgs, ... }:
    {
      systemd.services.storage-read-ahead = {
        description = "Raise the read-ahead of /storage/data";
        wantedBy = [ "storage-data.mount" ];
        after = [ "storage-data.mount" ];
        path = [ pkgs.util-linux ];
        serviceConfig.Type = "oneshot";
        # The kernel's 128 KB waits one round trip per request, a fifth of what the link carries.
        script = /* bash */ ''
          echo 1024 > "/sys/class/bdi/$(mountpoint --fs-devno /storage/data)/read_ahead_kb"
        '';
      };

      fileSystems."/storage/data" = {
        device = "soft@51.91.29.38:/storage/data";
        fsType = "sshfs";
        options = [
          # Mounted on first access, so a boot never waits on the link.
          "x-systemd.automount"
          "_netdev"
          # Jellyfin runs as its own user.
          "allow_other"
          # Only the storage host changes its files.
          "ro"
          "reconnect"
          "ServerAliveInterval=15"
          # soft: the key the storage host accepts.
          "IdentityFile=${config.age.secrets.ssh-key.path}"
        ];
      };
    };
}
