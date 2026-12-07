{ inputs, lib, ... }:
let
  inherit (inputs) nixpkgs;
  patches = lib.filesystem.listFilesRecursive ../../patches/NixOS/nixpkgs;
in
{
  # nixpkgs' nixosSystem, evaluated from nixpkgs with patches/nixpkgs applied.
  flake.lib.nixosSystem =
    args:
    let
      unpatched = nixpkgs.lib.nixosSystem args;
      # Each host evaluates itself on auto-upgrade, so the tree is built for the host's own system.
      pkgs = nixpkgs.legacyPackages.${unpatched.config.nixpkgs.hostPlatform.system};
      tree = pkgs.applyPatches {
        name = "nixpkgs-patched";
        src = nixpkgs;
        inherit patches;
      };
      # Keeps the input's rev and date, which nixpkgs' flake turns into the NixOS version.
      patched = (import "${tree}/flake.nix").outputs {
        self = patched // nixpkgs.sourceInfo // { outPath = "${tree}"; };
      };
    in
    if patches == [ ] then unpatched else patched.lib.nixosSystem args;
}
