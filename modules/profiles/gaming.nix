{ self, ... }:
{
  flake.nixosModules.gaming =
    { pkgs, ... }:
    {
      imports = [
        self.nixosModules.ankama-launcher
        self.nixosModules.steam
      ];

      environment.systemPackages = [ pkgs.heroic ];

      preservation.preserveAt."/persist".users.soft.directories = [
        "Games" # Heroic's installed games.
        ".config/heroic" # Login, library and Wine prefixes.
        ".local/share/umu" # Runtime umu would download again at each launch.
        ".config/unity3d" # Unity games' saves and settings.
      ];
    };
}
