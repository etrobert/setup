{ self, ... }:
{
  perSystem =
    {
      pkgs,
      lib,
      ...
    }:
    {
      packages = self.lib.onlySupported {
        # Steps the focused screen's brightness and logs the result, for fitting a brightness curve.
        brightness-step = pkgs.writeShellApplication {
          name = "brightness-step";
          meta.platforms = lib.platforms.linux;
          runtimeInputs = with pkgs; [
            coreutils
            ddcutil
            jq
            niri
            noctalia
            util-linux
            wirelesstools
          ];
          inheritPath = false;
          text = builtins.readFile ./brightness-step.sh;
        };
      };
    };
}
