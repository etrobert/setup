{
  flake.nixosModules.steam = _: {
    programs.steam.enable = true;

    preservation.preserveAt."/persist".users.soft.directories = [
      ".local/share/Steam" # Installed games and login.
      ".config/unity3d" # Unity games' saves and settings.
    ];

    allowedUnfreePackages = [
      "steam"
      "steam-unwrapped"
    ];
  };
}
