{ inputs, ... }:
{
  flake.nixosModules.diablerie =
    { config, ... }:
    {
      imports = [ inputs.diablerie.nixosModules.default ];

      # Fixed, for a reverse proxy configured outside this flake.
      ports.diablerie = 3000;

      services.diablerie = {
        enable = true;
        port = config.ports.diablerie;
      };
    };
}
