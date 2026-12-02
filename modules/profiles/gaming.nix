{ self, ... }:
{
  flake.nixosModules.gaming =
    { pkgs, ... }:
    {
      imports = [ self.nixosModules.ankama-launcher ];

      programs.steam.enable = true;

      environment.systemPackages = [ pkgs.heroic ];

      preservation.preserveAt."/persist".users.soft.directories = [
        "Games" # Heroic's installed games.
        ".local/share/Steam" # Installed games and login.
        ".config/heroic" # Login, library and Wine prefixes.
        ".local/share/umu" # Runtime umu would download again at each launch.
        ".config/unity3d" # Unity games' saves and settings.
      ];

      allowedUnfreePackages = [
        "steam"
        "steam-unwrapped"
      ];
    };
}
