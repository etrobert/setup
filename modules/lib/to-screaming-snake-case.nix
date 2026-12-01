{ lib, ... }:
{
  flake.lib.toScreamingSnakeCase =
    str:
    lib.concatMapStrings (c: if builtins.match "[A-Za-z0-9]" c != null then lib.toUpper c else "_") (
      lib.stringToCharacters str
    );
}
