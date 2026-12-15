{ pkgs, ... }:
let
  customSpell =
    pkgs.runCommand "nvim-spell-custom"
      {
        nativeBuildInputs = [ pkgs.neovim-unwrapped ];
      }
      ''
        mkdir -p $out/spell
        HOME=$(mktemp -d) nvim --headless --clean \
          -c "mkspell $out/spell/custom ${./words.add}" \
          -c "qa!"
      '';

  frSpl = pkgs.fetchurl {
    url = "https://ftp.nluug.nl/pub/vim/runtime/spell/fr.utf-8.spl";
    hash = "sha256-q/uXArmNiHwXWs5Y8as5cz3AjQO2dNkU9WNE74bmO2E=";
  };

  frSpell = pkgs.runCommand "nvim-spell-fr" { } ''
    mkdir -p $out/spell
    cp ${frSpl} $out/spell/fr.utf-8.spl
  '';

  deSpl = pkgs.fetchurl {
    url = "https://ftp.nluug.nl/pub/vim/runtime/spell/de.utf-8.spl";
    hash = "sha256-c8cQfqM5hWzb6SHeuSpFk5xN5uucByYdobndGfaDo9E=";
  };

  deSpell = pkgs.runCommand "nvim-spell-de" { } ''
    mkdir -p $out/spell
    cp ${deSpl} $out/spell/de.utf-8.spl
  '';
in
{
  plugins = [
    {
      plugin = customSpell;
      config = /* lua */ ''
        vim.opt.spelllang = "en,fr,de,custom"
        -- zg adds here; the words move into the repo's words.add by hand
        local spellfile = vim.fn.stdpath("data") .. "/spell/local.utf-8.add"
        vim.fn.mkdir(vim.fn.fnamemodify(spellfile, ":h"), "p")
        vim.opt.spellfile = spellfile
        if vim.fn.filereadable(spellfile) == 1 then
          local pending = vim.tbl_filter(function(line)
            return line ~= "" and not vim.startswith(line, "#")
          end, vim.fn.readfile(spellfile))
          if #pending > 0 then
            vim.schedule(function()
              vim.notify(("spell: %d word(s) in %s not in the repo"):format(#pending, vim.fn.fnamemodify(spellfile, ":~")))
            end)
          end
        end
        vim.api.nvim_create_autocmd("FileType", {
          pattern = { "markdown", "gitcommit", "text" },
          callback = function()
            if vim.bo.modifiable then
              vim.opt_local.spell = true
            end
          end,
        })
      '';
    }
    { plugin = frSpell; }
    { plugin = deSpell; }
  ];
}
