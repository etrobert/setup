{ inputs, ... }:
{
  flake.nixosModules.flatpak =
    { pkgs, ... }:
    {
      imports = [ inputs.nix-flatpak.nixosModules.nix-flatpak ];

      services.flatpak = {
        enable = true;

        # Unfree in nixpkgs, so uncached and impractical to build locally;
        # Flathub ships prebuilt binaries.
        packages = [ "com.bambulab.BambuStudio" ];
      };

      # Bazaar's catalog comes from the system's flatpak remotes.
      environment.systemPackages = [ pkgs.bazaar ];

      preservation.preserveAt."/persist" = {
        directories = [
          "/var/lib/flatpak" # Installed flatpaks.
        ];
        users.soft.directories = [
          ".var/app/com.bambulab.BambuStudio" # Printer access codes, profiles and the 116M network plugin.
        ];
      };
    };
}
