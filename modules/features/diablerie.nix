{ inputs, ... }:
{
  flake.nixosModules.diablerie =
    { config, ... }:
    {
      imports = [ inputs.diablerie.nixosModules.default ];

      # Fixed, for a reverse proxy configured outside this flake.
      ports.diablerie = 3000;

      age.secrets.diablerie-smtp.file = ../../secrets/diablerie-smtp.age;

      services.diablerie = {
        enable = true;
        environmentFile = config.age.secrets.diablerie-smtp.path;
        port = config.ports.diablerie;
      };
    };
}
