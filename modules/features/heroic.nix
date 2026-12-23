{
  flake.nixosModules.heroic =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.heroic ];

      preservation.preserveAt."/persist".users.soft.directories = [
        "Games" # Installed games.
        ".config/heroic" # Login, library and Wine prefixes.
        ".local/share/umu" # Runtime umu would download again at each launch.
      ];
    };
}
