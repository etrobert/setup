_: {
  flake.nixosModules.jellyfin =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      # The build for the installed Jellyfin, from the author's plugin repository manifest.
      enhanced = rec {
        version = "12.19.0.0";
        files = pkgs.fetchzip {
          url = "https://github.com/n00bcodr/Jellyfin-Enhanced/releases/download/${version}/Jellyfin.Plugin.JellyfinEnhanced_12.0.0.zip";
          hash = "sha256-CtP5GfQ+oWBKesFzI9lYx67GT5pSmmeqG+EVuAThhds=";
          stripRoot = false;
        };
      };

      plugins = "${config.services.jellyfin.dataDir}/plugins";

      # A copy, not a link: Jellyfin writes the plugin's status into meta.json.
      writeEnhanced = /* bash */ ''
        mkdir --parents '${plugins}'
        # This is the whole list: a plugin installed in the UI goes at the next restart.
        find '${plugins}' -mindepth 1 -maxdepth 1 -type d ! -name configurations -exec rm --recursive {} +
        cp --recursive --no-preserve=mode '${enhanced.files}' '${plugins}/Jellyfin Enhanced_${enhanced.version}'
      '';

      libraries = {
        Movies = {
          type = "movies";
          paths = [
            "/storage/data/media/movies"
            "/tank/media/movies"
          ];
        };
        Shows = {
          type = "tvshows";
          paths = [
            "/storage/data/media/tv"
            "/tank/media/tv"
          ];
        };
      };

      root = "${config.services.jellyfin.dataDir}/root/default";

      # libraries is the whole list: one added in the UI goes at the next restart.
      removeUndeclared = /* bash */ ''
        for dir in '${root}'/*/; do
          case "$(basename "$dir")" in
            ${lib.concatMapStringsSep "|" lib.escapeShellArg (lib.attrNames libraries)}) ;;
            *) rm --recursive -- "$dir" ;;
          esac
        done
      '';

      # Jellyfin registers a new library only at its next library scan.
      writeLibrary =
        name:
        { type, paths }:
        let
          dir = "${root}/${name}";
        in
        /* bash */ ''
          mkdir --parents '${dir}'
          touch '${dir}/${type}.collection'
          rm --force '${dir}'/*.mblink
          ${lib.concatImapStrings (i: path: "printf '%s' '${path}' > '${dir}/${toString i}.mblink'\n") paths}
        '';

      # File watching sees nothing on a network mount, so new files wait for a scan.
      # The file is named after Jellyfin's id for its library scan.
      scanOften = /* bash */ ''
        mkdir --parents '${config.services.jellyfin.configDir}/ScheduledTasks'
        echo '[{"Type":"IntervalTrigger","IntervalTicks":${toString (15 * 60 * 10000000)}}]' \
          > '${config.services.jellyfin.configDir}/ScheduledTasks/7738148f-fcd0-7979-c7ce-b148e06b3aed.js'
      '';

      # The transcode logs are the only record of the quality people watch in.
      keepLogs = /* bash */ ''
        sed --in-place 's|<LogFileRetentionDays>.*<|<LogFileRetentionDays>90<|' '${config.services.jellyfin.configDir}/system.xml'
        # sed succeeds without a match.
        grep --quiet '<LogFileRetentionDays>90<' '${config.services.jellyfin.configDir}/system.xml'
      '';

      # The activity log is the only dated record of every play.
      # Jellyfin's cleanup task refuses to run on a negative value.
      keepActivity = /* bash */ ''
        sed --in-place 's|<ActivityLogRetentionDays>.*<|<ActivityLogRetentionDays>-1<|' '${config.services.jellyfin.configDir}/system.xml'
        # sed succeeds without a match.
        grep --quiet '<ActivityLogRetentionDays>-1<' '${config.services.jellyfin.configDir}/system.xml'
      '';
    in
    {
      services = {
        jellyfin = {
          enable = true;

          hardwareAcceleration = {
            enable = true;
            type = "vaapi";
            # The RX 9070 XT by PCI path: renderD numbers can swap with the iGPU's.
            device = "/dev/dri/by-path/pci-0000:03:00.0-render";
          };

          transcoding = {
            enableHardwareEncoding = true;
            hardwareEncodingCodecs.hevc = true;
            # The card's VLD profiles in vainfo.
            hardwareDecodingCodecs = {
              h264 = true;
              hevc = true;
              hevc10bit = true;
              vp9 = true;
              av1 = true;
            };
          };

          forceEncodingConfig = true;
        };

        # Jellyfin's own login is the gate; 8096 itself is opened nowhere.
        caddy.virtualHosts."watch.etiennerobert.com".extraConfig = /* caddy */ ''
          reverse_proxy localhost:8096
        '';
      };

      # Jellyfin tone-maps HDR on AMD through OpenCL, which needs ROCm's runtime.
      hardware.amdgpu.opencl.enable = true;

      preservation.preserveAt."/persist".directories = [
        {
          # Users and watched status.
          directory = config.services.jellyfin.dataDir;
          inherit (config.services.jellyfin) user group;
          mode = "0700";
        }
      ];

      systemd.services.jellyfin = {
        # A scan before the mounts marks the libraries missing.
        unitConfig.RequiresMountsFor = [
          "/storage/data"
          "/tank/media"
        ];

        # ROCm's OpenCL opens /dev/kfd next to the render node the module allows.
        serviceConfig.DeviceAllow = [ "/dev/kfd rw" ];

        # preStart, not tmpfiles: Jellyfin caches options.xml, so a change must restart it.
        # mkBefore: the module's own preStart exits early when encoding.xml is unchanged.
        preStart = lib.mkBefore (
          lib.concatLines (
            [
              removeUndeclared
              writeEnhanced
              keepLogs
              keepActivity
              scanOften
            ]
            ++ lib.mapAttrsToList writeLibrary libraries
          )
        );
      };
    };
}
