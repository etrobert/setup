{ self, ... }:
{
  flake.nixosModules.sonarr =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      port = config.services.sonarr.settings.server.port;

      sonarr-setup =
        self.legacyPackages.${pkgs.stdenv.hostPlatform.system}.writers.writeNuBin "sonarr-setup" { }
          (builtins.readFile ./setup.nu);
    in
    {
      services = {
        sonarr = {
          enable = true;

          # soft:users owns the library and the landing zone; imports write into both.
          user = "soft";
          group = "users";

          settings = {
            # Sonarr defaults to *; only tsnsrv on loopback should reach it.
            server.bindaddress = "127.0.0.1";

            # No login: the tailnet is the only access control.
            # Not the default None: the UI then locks itself behind a setup modal that refuses None.
            # Capitalised: Sonarr parses the value as a C# enum, case-sensitively.
            auth.method = "External";
          };
        };

        tsnsrv.services.sonarr.toURL = "http://127.0.0.1:${toString port}";
      };

      preservation.preserveAt."/persist".directories = [
        {
          directory = config.services.sonarr.dataDir; # The monitored series.
          inherit (config.services.sonarr) user group;
          mode = "0700";
        }
      ];

      systemd.services = {
        sonarr = {
          # The library watcher is created once at start and never retried; before the mount it dies.
          unitConfig.RequiresMountsFor = [ "/tank/media" ];

          # No login on the tailnet, so a UI click must not reach the rest of what soft owns.
          serviceConfig = {
            ProtectSystem = "strict";
            ProtectHome = true;
            # SQLite spills statement journals to /tmp, read-only under strict.
            PrivateTmp = true;
            # One mount for tv/ and torrents/: a hardlink across two bind mounts fails with EXDEV.
            ReadWritePaths = [
              config.services.sonarr.dataDir
              "/tank/media"
            ];
            InaccessiblePaths = [ "/run/agenix.d" ];
          };
        };

        sonarr-setup = {
          description = "Declare Sonarr's indexer, download client, library and notification";
          # Testing the indexer needs DNS, which is MagicDNS.
          after = [
            "sonarr.service"
            "tailscaled-autoconnect.service"
          ];
          wantedBy = [ "sonarr.service" ];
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
              (lib.getExe sonarr-setup)
              "http://127.0.0.1:${toString port}"
              config.age.secrets.c411-api-key.path
              "http://127.0.0.1${config.services.ntfy-sh.settings.listen-http}"
              (toString config.ports.transmission)
            ];
            # soft owns the c411 key.
            User = "soft";
            # Oneshots have no start timeout by default; the wait loops would hang silently.
            TimeoutStartSec = "5min";
          };
        };
      };
    };
}
