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

        # Seerr's own login, with Jellyfin accounts, is the gate.
        caddy.virtualHosts."seerr.etiennerobert.com".extraConfig = /* caddy */ ''
          reverse_proxy 127.0.0.1:${toString config.ports.seerr}
        '';
      };

      # The connections to Jellyfin, Radarr and Sonarr, and the requests.
      preservation.preserveAt."/persist".directories = [
        {
          directory = state;
          # systemd stores DynamicUser state as nobody; root-owned, Seerr can't save its settings.
          user = "nobody";
          group = "nogroup";
          # Hides DynamicUser state from recycled uids; systemd won't fix it.
          configureParent = true;
          parent.mode = "0700";
        }
      ];

      systemd.services.seerr = {
        # Seerr defaults to all interfaces; only the proxies on loopback should reach it.
        environment.HOST = "127.0.0.1";

        # Started by a switch before that mount, Seerr loses the setup made in the meantime.
        unitConfig.RequiresMountsFor = [ state ];
      };
    };
}
