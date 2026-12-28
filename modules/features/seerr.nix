{
  flake.nixosModules.seerr =
    { config, ... }:
    let
      state = "/var/lib/private/seerr";
    in
    {
      ports.seerr = "auto";

      services = {
        seerr = {
          enable = true;
          stateRevision = 1;
          port = config.ports.seerr;
        };

        tsnsrv.services.seerr.toURL = "http://127.0.0.1:${toString config.ports.seerr}";
      };

      # The connections to Jellyfin, Radarr and Sonarr, and the requests.
      preservation.preserveAt."/persist".directories = [
        {
          directory = state;
          # Hides DynamicUser state from recycled uids; systemd won't fix it.
          configureParent = true;
          parent.mode = "0700";
        }
      ];

      systemd.services.seerr = {
        # Started by a switch before that mount, Seerr loses the setup made in the meantime.
        unitConfig.RequiresMountsFor = [ state ];
      };
    };
}
