_: {
  perSystem =
    { pkgs, self', ... }:
    {
      packages.vscode-wrapped = self'.legacyPackages.wrapPackage {
        package = pkgs.vscode-with-extensions.override {
          vscodeExtensions = with pkgs.vscode-extensions; [
            eamodio.gitlens
            oderwat.indent-rainbow
            pkief.material-icon-theme
            vscodevim.vim
            aaron-bond.better-comments
            # github.copilot-chat
            usernamehw.errorlens
            ms-vsliveshare.vsliveshare

            # JavaScript/TypeScript
            esbenp.prettier-vscode
            dbaeumer.vscode-eslint
            yoavbls.pretty-ts-errors
            bradlc.vscode-tailwindcss

            # Other Languages
            davidanson.vscode-markdownlint
            rust-lang.rust-analyzer
            # yinfei.luahelper
          ];
        };
        inheritPath = true;
        # Each launch starts from the repo's settings; changes made in the UI last until the next one
        run = [
          /* bash */ ''
            user_data="''${XDG_CONFIG_HOME:-$HOME/.config}/vscode-wrapped"
            ${pkgs.coreutils}/bin/install -D --mode=0644 ${./settings.json} "$user_data/User/settings.json"
            ${pkgs.coreutils}/bin/install -D --mode=0644 ${./keybindings.json} "$user_data/User/keybindings.json"
          ''
        ];
        flags = [ ''--user-data-dir="$user_data"'' ];
      };
    };
}
