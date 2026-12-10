{ self, ... }:
{
  perSystem =
    {
      pkgs,
      lib,
      self',
      ...
    }:
    {
      packages =
        let
          niri = pkgs.niri.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ lib.filesystem.listFilesRecursive ../../../patches/niri-wm/niri;
          });
        in
        self.lib.onlySupported {
          niri-wrapped = self'.legacyPackages.wrapPackage {
            package = niri;
            env.NIRI_CONFIG = "${./config.kdl}";
            prefix.XCURSOR_PATH = "${pkgs.bibata-cursors}/share/icons";

            runtimeInputs = [
              self'.packages.brightness-step
              self'.packages.noctalia-wrapped
              self'.packages.ocr-region
              self'.packages.scale-floating-window
              self'.packages.window-screenshot
              pkgs.nirius
              pkgs.xwayland-satellite
            ];
            inheritPath = true;
            # niri.service points at the unwrapped binary; patch it to use the wrapper.
            filesToPatch = [ "$out/share/systemd/user/niri.service" ];
            # Fail the build on an invalid config rather than at compositor start-up.
            checks = [ "${niri}/bin/niri validate --config ${./config.kdl}" ];
            # Required for niri to register as a session with the display manager.
            passthru.providedSessions = niri.passthru.providedSessions;
          };
        };
    };
}
