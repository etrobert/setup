{
  flake.nixosModules.steam = {
    programs.steam.enable = true;

    preservation.preserveAt."/persist".users.soft.directories = [
      ".local/share/Steam" # Installed games and login.
    ];

    allowedUnfreePackages = [
      "steam"
      "steam-unwrapped"
    ];
  };
}
