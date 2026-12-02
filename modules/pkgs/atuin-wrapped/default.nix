{ self, ... }:
let
  inherit (self.nixosConfigurations.peira.config.services.atuin) port;
in
{
  perSystem =
    {
      pkgs,
      self',
      ...
    }:
    {
      packages.atuin-wrapped =
        let
          configFile = (pkgs.formats.toml { }).generate "atuin-config.toml" {
            # Self-hosted (modules/features/atuin-server.nix), so sync_protocol = Auto
            # picks the legacy protocol rather than Hub. Plaintext inside WireGuard.
            sync_address = "http://peira:${toString port}";
            sync_frequency = "0";

            # Unset counts as on: it binds `?` on an empty prompt, which swallows our `??` alias.
            ai.enabled = false;

            ui.columns = [
              "exit"
              "duration"
              "time"
              # Narrower than the default 15: the longest hostname here is "charon".
              {
                type = "host";
                width = 6;
              }
              "command"
            ];
          };

          configDir = pkgs.linkFarm "atuin-config" [
            {
              name = "config.toml";
              path = configFile;
            }
          ];
        in
        self'.legacyPackages.wrapPackage {
          package = pkgs.atuin;
          setDefaults.ATUIN_CONFIG_DIR = configDir;
        };
    };
}
