{ inputs, ... }:
{
  perSystem =
    { pkgs, self', ... }:
    let
      # Local providers replace the default GitHub clones, so a sync runs offline and moves with flake.lock.
      settings = (pkgs.formats.yaml { }).generate "settings.yml" {
        resource_providers = [
          {
            name = "trash-guides";
            type = "trash-guides";
            path = "${inputs.trash-guides}";
            replace_default = true;
          }
          # The configs use no config templates or includes.
          {
            name = "config-templates";
            type = "config-templates";
            path = "${pkgs.emptyDirectory}";
            replace_default = true;
          }
        ];
      };
    in
    {
      packages.recyclarr-wrapped = self'.legacyPackages.wrapPackage {
        package = pkgs.recyclarr;
        runtimeInputs = [ pkgs.coreutils ];
        # Recyclarr reads settings.yml only from its config dir; without its state there it adopts by name.
        run = [
          ''export RECYCLARR_CONFIG_DIR="$(mktemp --directory)"''
          ''ln --symbolic ${settings} "$RECYCLARR_CONFIG_DIR/settings.yml"''
        ];
      };
    };
}
