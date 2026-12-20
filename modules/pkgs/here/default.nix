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
      packages = self.lib.onlySupported {
        here = self'.legacyPackages.wrapPackage {
          package = lib.addMetaAttrs { platforms = lib.platforms.linux; } (
            pkgs.writers.writePython3Bin "here" {
              libraries = [ pkgs.python3Packages.pygobject3 ];
            } (builtins.readFile ./here.py)
          );
          env.GI_TYPELIB_PATH = "${pkgs.geoclue2}/lib/girepository-1.0";
        };
      };
    };
}
