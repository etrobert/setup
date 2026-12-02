# Fails on a dependency's input locked apart from our input of the same name.
{ self, lib, ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      inherit (lib.importJSON "${self}/flake.lock") nodes root;
      ours = nodes.${root}.inputs;

      # A list target is already a follows; a string names a node of its own.
      missing = lib.concatLists (
        lib.mapAttrsToList (
          input: node:
          lib.mapAttrsToList (name: _: ''${input}.inputs.${name}.follows = "${name}";'') (
            lib.filterAttrs (
              name: target: ours ? ${name} && builtins.isString target && target != ours.${name}
            ) nodes.${node}.inputs or { }
          )
        ) ours
      );
    in
    {
      checks.duplicate-inputs = pkgs.runCommand "duplicate-inputs-check" { } (
        if missing == [ ] then
          "touch $out"
        else
          ''
            cat <<'EOF'
            Some dependencies lock their own copy of an input this flake already has,
            so it gets fetched twice. Make them reuse ours by adding to the inputs in flake.nix:

            ${lib.concatMapStrings (line: "  ${line}\n") missing}EOF
            exit 1
          ''
      );
    };
}
