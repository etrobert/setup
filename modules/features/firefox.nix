{ self, ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      inherit (self.lib) browserConfig;

      makeFirefox =
        extraSettings:
        pkgs.wrapFirefox pkgs.firefox-unwrapped {
          extraPrefs = browserConfig.renderDefaultPrefs (
            browserConfig.sharedSettings
            # The redesigned sidebar: launcher strip plus panels. Vertical tabs
            # are what keep the strip permanently visible.
            // {
              "sidebar.revamp" = true;
              "sidebar.verticalTabs" = true;
            }
            // extraSettings
          );
          extraPolicies = browserConfig.sharedPolicies;
        };
    in
    {
      packages = {
        firefox-wrapped = makeFirefox { };

        # Hardware AV1 decode is broken on the i915 iGPU; software decode of the
        # same streams pins the CPU, so turn AV1 off there instead.
        firefox-wrapped-no-av1 = makeFirefox { "media.av1.enabled" = false; };
      };
    };

  flake.nixosModules.firefox =
    { config, pkgs, ... }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
      inherit (self.packages.${system}) firefox-wrapped firefox-wrapped-no-av1;
    in
    {
      environment.systemPackages = [
        (if config.gpu.hasAv1Decode then firefox-wrapped else firefox-wrapped-no-av1)
      ];

      preservation.preserveAt."/persist".users.soft.directories = [
        ".config/mozilla" # Browser logins, tabs and extensions.
      ];
    };
}
