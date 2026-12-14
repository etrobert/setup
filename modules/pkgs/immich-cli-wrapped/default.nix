_: {
  perSystem =
    { pkgs, self', ... }:
    {
      packages.immich-cli-wrapped = self'.legacyPackages.wrapPackage {
        package = pkgs.immich-cli;
        setDefaults.IMMICH_INSTANCE_URL = "http://photos/api";
        # A bare assignment, so `set -e` aborts on an unreadable secret.
        run = [
          ''IMMICH_API_KEY="''${IMMICH_API_KEY:-$(< /run/agenix/immich-api-key)}"''
          "export IMMICH_API_KEY"
        ];
      };
    };
}
