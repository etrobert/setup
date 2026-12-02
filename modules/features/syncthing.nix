_: {
  flake.nixosModules.syncthing =
    { config, self, ... }:
    let
      host = config.networking.hostName;
    in
    {
      age.secrets = {
        syncthing-cert.file = ../../secrets/syncthing-${host}-cert.age;
        syncthing-key.file = ../../secrets/syncthing-${host}-key.age;
      };

      services.syncthing = {
        enable = true;
        user = "soft";
        dataDir = "/home/soft";
        openDefaultPorts = true;
        settings = self.lib.syncthingSettings { dataDir = "/home/soft"; };
        # Keeps the device ID pinned in syncthing-settings.nix across reinstalls.
        cert = config.age.secrets.syncthing-cert.path;
        key = config.age.secrets.syncthing-key.path;
      };

      preservation.preserveAt."/persist".users.soft.directories = [
        # Re-downloading it each boot would lose edits not yet synced.
        "sync"
        # Index database; without it every boot re-hashes all of sync.
        ".config/syncthing"
      ];
    };
}
