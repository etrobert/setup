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
            gnused
            jq
            networkmanager
            niri
            noctalia
            util-linux
          ];
          inheritPath = false;
          text = builtins.readFile ./brightness-step.sh;
        };
      };
    };
}
