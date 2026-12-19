{ self, ... }:
{
  flake = {
    nixosModules.neovim =
      { pkgs, lib, ... }:
      {
        environment.systemPackages = [
          self.packages.${pkgs.stdenv.hostPlatform.system}.neovim-wrapped
        ];

        # No text/*, which would also claim text/html and text/calendar.
        xdg.mime.defaultApplications = lib.genAttrs [
          "application/json"
          "application/toml"
          "application/xml"
          "application/yaml"
          "text/css"
          "text/csv"
          "text/javascript"
          "text/markdown"
          "text/plain"
          "text/rust"
          "text/vnd.trolltech.linguist" # .ts
          "text/x-*"
        ] (_: "org.neovim.nvim.desktop");

        # Undo history, marks and registers.
        preservation.preserveAt."/persist".users.soft.directories = [ ".local/state/nvim" ];
      };

    darwinModules.neovim =
      { pkgs, ... }:
      {
        environment.systemPackages = [
          self.packages.${pkgs.stdenv.hostPlatform.system}.neovim-wrapped
        ];
      };
  };
}
