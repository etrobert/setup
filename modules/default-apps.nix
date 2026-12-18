_: {
  flake.nixosModules.default-apps =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      options.defaultApps = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        description = ''
          Apps to install and open every file type they declare with.
          `xdg.mime.defaultApplications` takes precedence.
        '';
      };

      config.environment.systemPackages = config.defaultApps ++ [
        (pkgs.runCommand "default-apps" { nativeBuildInputs = [ pkgs.desktop-file-utils ]; } ''
          cp ${lib.concatMapStringsSep " " (app: "${app}/share/applications/*.desktop") config.defaultApps} .
          update-desktop-database .
          mkdir --parents $out/etc/xdg
          {
            echo "[Default Applications]"
            tail --lines=+2 mimeinfo.cache
          } > $out/etc/xdg/mimeapps.list
        '')
      ];
    };
}
