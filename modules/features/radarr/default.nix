{ self, ... }:
{
  flake.nixosModules.radarr =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      port = config.services.radarr.settings.server.port;

      radarr-setup = pkgs.writers.writeNuBin "radarr-setup" {
        runtimeInputs = [ self.packages.${pkgs.stdenv.hostPlatform.system}.recyclarr-wrapped ];
        inheritPath = false;
      } (builtins.readFile ./setup.nu);
    in
    {
      services = {
        radarr = {
          enable = true;

          # soft:users owns the library.
          user = "soft";
          group = "users";

          settings = {
            # Radarr defaults to *; only tsnsrv on loopback should reach it.
            server.bindaddress = "127.0.0.1";

            # No login: the tailnet is the only access control.
            # Not the default None: the UI then locks itself behind a setup modal that refuses None.
            # Capitalised: Radarr parses the value as a C# enum, case-sensitively.
            auth.method = "External";
          };
        };

        tsnsrv.services.radarr.toURL = "http://127.0.0.1:${toString port}";
      };

      age.secrets = {
        c411-api-key = {
          file = ../../../secrets/c411-api-key.age;
          owner = "soft";
        };
        jellyfin-api-key = {
          file = ../../../secrets/jellyfin-api-key.age;
          owner = "soft";
        };
      };

      users.groups.transmission.gid = config.ids.gids.transmission;

      preservation.preserveAt."/persist".directories = [
        {
          directory = config.services.radarr.dataDir; # The monitored movies.
          inherit (config.services.radarr) user group;
          mode = "0700";
        }
      ];

      systemd.services = {
        radarr = {
          # The library watcher is created once at start and never retried; before the mount it dies.
          unitConfig.RequiresMountsFor = [ "/storage/data" ];

          # No login on the tailnet, so a UI click must not reach the rest of what soft owns.
          serviceConfig = {
            # To hardlink the torrents, it must be able to write them.
            SupplementaryGroups = [ "transmission" ];
            ProtectSystem = "strict";
            ReadWritePaths = [
              config.services.radarr.dataDir
              "/storage/data"
            ];
            InaccessiblePaths = [ "/run/agenix.d" ];
          };
        };

        radarr-setup = {
          description = "Declare Radarr's indexer, download client, library, quality profile and notification";
          # Testing the indexer needs DNS, which is MagicDNS.
          after = [
            "radarr.service"
            "tailscaled-autoconnect.service"
          ];
          wantedBy = [ "radarr.service" ];
          # Longer than 5 attempts at TimeoutStartSec, so the burst always caps the retries.
          startLimitIntervalSec = 1800;

          serviceConfig = {
            Type = "oneshot";
            # Tailscale runs before it has fetched its peers, so MagicDNS names fail for a few seconds.
            Restart = "on-failure";
            RestartSec = "5s";
            # direct: the ntfy OnFailure= alert fires only once the retries run out.
            RestartMode = "direct";
            # Stays active so switch-to-configuration reruns it when setup.nu changes.
            RemainAfterExit = true;
            ExecStart = lib.escapeShellArgs [
              (lib.getExe radarr-setup)
              "http://127.0.0.1:${toString port}"
              config.age.secrets.c411-api-key.path
              self.lib.ntfyUrl
              config.age.secrets.ntfy-password.path
              config.age.secrets.jellyfin-api-key.path
              ./recyclarr.yml
            ];
            # soft owns the secrets.
            User = "soft";
            # Oneshots have no start timeout by default; the wait loops would hang silently.
            TimeoutStartSec = "5min";
          };
        };
      };
    };
}
