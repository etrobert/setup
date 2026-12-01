{
  flake.nixosModules.chromium =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.chromium ];

      programs.chromium = {
        enable = true;

        # Chromium ignores the search-provider URLs unless Enabled is set.
        defaultSearchProviderEnabled = true;
        defaultSearchProviderSearchURL = "https://duckduckgo.com/?q={searchTerms}";
        defaultSearchProviderSuggestURL = "https://duckduckgo.com/ac/?q={searchTerms}&type=list";

        # No policy covers it, so only profiles created after this get it.
        initialPrefs.browser.ctrl_tab_mru = true;

        extensions = [
          "fcoeoabgfenejglbffodgkkbkcdhcgfn" # Claude in Chrome
          "nngceckbapebfimnlniiiahkandclblb" # Bitwarden
          "ddkjiahejlhfcafbddmgiahcphecmpfh" # uBlock Origin Lite
          "khncfooichmfjbepaaaebmommgaepoid" # Unhook
          "mnjggcdmjocbbbhaepdhchncahnbgone" # SponsorBlock
          "enamippconapkdmgfgjchkhakpfinmaj" # DeArrow
          "dbepggeogbaibhgnhhndojpepiihcmeb" # Vimium
        ];

        extraOpts = {
          PasswordManagerEnabled = false;
          BlockThirdPartyCookies = true;
        };
      };

      preservation.preserveAt."/persist".users.soft.directories = [
        ".config/chromium" # Browser logins, tabs and extensions.
      ];
    };
}
