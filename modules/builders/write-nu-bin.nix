# nixpkgs' writeNuBin accepts a `check` but, unlike its writeFish, defaults it
# to none — so a parse error builds clean and surfaces only when the script next
# runs, which for a timer means a notification that silently never arrives.
# nu-check parses without executing.
_: {
  perSystem =
    { pkgs, lib, ... }:
    {
      writers.writeNuBin =
        name: args:
        pkgs.writers.writeNuBin name (
          removeAttrs args [
            "runtimeInputs"
            "inheritPath"
          ]
          // {
            makeWrapperArgs =
              (
                if args.inheritPath or true then
                  lib.optionals (args ? runtimeInputs) [
                    "--prefix"
                    "PATH"
                    ":"
                    (lib.makeBinPath args.runtimeInputs)
                  ]
                else
                  [
                    "--set"
                    "PATH"
                    (lib.makeBinPath args.runtimeInputs or [ ])
                  ]
              )
              ++ args.makeWrapperArgs or [ ];
            check = pkgs.writeShellScript "nu-check" ''
              set -e
              ${lib.getExe pkgs.nushell} --no-config-file --commands "nu-check --debug '$1'"
              ${lib.optionalString (args ? check) ''${args.check} "$1"''}
            '';
          }
        );
    };
}
