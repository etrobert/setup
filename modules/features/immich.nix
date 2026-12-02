_: {
  flake.nixosModules.immich =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      # Some HDR videos wedge ffmpeg in Immich's VAAPI + software-tonemap
      # fallback: it spins on CPU forever instead of exiting. Immich only walks
      # on to its software-only rung when ffmpeg *fails*, and videoConversion
      # runs at concurrency 1, so one hang parks the whole video queue (and any
      # restart of this unit). Time-boxing turns the hang into that failure.
      ffmpeg-timeboxed = pkgs.writeShellApplication {
        name = "ffmpeg";
        inheritPath = false;

        runtimeInputs = [ pkgs.coreutils ];

        text = ''
          exec timeout --signal=KILL 10m ${lib.getExe pkgs.jellyfin-ffmpeg} "$@"
        '';
      };
    in
    {
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ config.services.immich.port ];

      # Machine-learning models; otherwise fetched into RAM at every boot.
      preservation.preserveAt."/persist".directories = [ "/var/cache/immich" ];

      services = {
        # Immich reaches Postgres over /run/postgresql, so the TCP listener earns
        # nothing and only collides with the lafraise dev database on 5432.
        # Disabling because port is used by LaFraise
        postgresql.settings.listen_addresses = lib.mkForce "";

        immich = {
          enable = true;
          host = "0.0.0.0";
          mediaLocation = "/tank/photos";

          environment.IMMICH_LOG_LEVEL = "verbose";

          # The default, [ ], sets PrivateDevices=true, which hides /dev/dri from
          # the unit. ffmpeg.accel below then throws before the transcode even
          # starts, with no software fallback, so the two go together.
          # The 9070 XT: transcodes ~3.7x faster than the iGPU.
          accelerationDevices = [ "/dev/dri/by-path/pci-0000:03:00.0-render" ];

          settings = {
            backup.database.enabled = true;
            ffmpeg.accel = "vaapi";
            # "auto" picks the highest renderD*, ignoring DeviceAllow, so name the 9070 XT's node.
            ffmpeg.preferredHwDevice = "renderD128";
            newVersionCheck.enabled = false;
            storageTemplate.enabled = true;
          };
        };

        tsnsrv.services.photos.toURL = "http://127.0.0.1:${toString config.services.immich.port}";
      };

      systemd.services.immich-server = {
        unitConfig.RequiresMountsFor = [ config.services.immich.mediaLocation ];

        # fluent-ffmpeg prefers this over the ffmpeg it finds on PATH.
        environment.FFMPEG_PATH = lib.getExe ffmpeg-timeboxed;
      };
    };
}
