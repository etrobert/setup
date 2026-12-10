_: {
  perSystem =
    { pkgs, self', ... }:
    {
      packages.yt-dlp-wrapped = self'.legacyPackages.wrapPackage {
        package = pkgs.yt-dlp;
        # --exec and external downloaders run commands from the user's PATH.
        inheritPath = true;
        flags = [ "--plugin-dirs ${./plugins}" ];
      };
    };
}
