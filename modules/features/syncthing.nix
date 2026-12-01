_: {
  flake.nixosModules.syncthing =
    { self, ... }:
    {
      services.syncthing = {
        enable = true;
        user = "soft";
        dataDir = "/home/soft";
        openDefaultPorts = true;
        settings = self.lib.syncthingSettings { dataDir = "/home/soft"; };
      };

      preservation.preserveAt."/persist".users.soft.directories = [
        # Re-downloading it each boot would lose edits not yet synced.
        "sync"
        # Index database; without it every boot re-hashes all of sync.
        ".config/syncthing"
      ];
    };
}
