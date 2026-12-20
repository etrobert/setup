{ self, ... }:
{
  perSystem =
    { pkgs, self', ... }:
    {
      packages.ntfy-wrapped = self'.legacyPackages.wrapPackage {
        package = pkgs.ntfy-sh;
        # --set-default, so an NTFY_TOPIC in the environment still wins for ad-hoc
        # overrides.
        setDefaults.NTFY_TOPIC = "${self.lib.ntfyUrl}/home";
        # `ntfy subscribe` runs its command through sh and passes PATH on to it.
        inheritPath = true;
        run = [
          ''NTFY_USER="''${NTFY_USER:-machines:$(< /run/agenix/ntfy-password)}"''
          "export NTFY_USER"
        ];
      };
    };
}
