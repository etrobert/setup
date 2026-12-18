_: {
  flake.nixosModules.default-apps =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      desktopFiles = map (app: "${app}/share/applications/*.desktop") config.defaultApps;

      mimeappsList =
        pkgs.runCommand "default-apps" { nativeBuildInputs = [ pkgs.desktop-file-utils ]; }
          ''
            cp ${toString desktopFiles} .
            update-desktop-database .
            mkdir --parents $out/etc/xdg
            {
              echo "[Default Applications]"
              tail --lines=+2 mimeinfo.cache
            } > $out/etc/xdg/mimeapps.list
          '';
    in
    {
      options.defaultApps = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        description = ''
          Apps to install and open every file type they declare with.
          `xdg.mime.defaultApplications` takes precedence.
        '';
      };

      config.environment.systemPackages = config.defaultApps ++ [ mimeappsList ];
    };
}
