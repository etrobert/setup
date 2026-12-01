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
        # Without its index syncthing rescans and may re-pull everything.
        ".config/syncthing"
      ];
    };
}
