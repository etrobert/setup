---
paths:
  - "**/*.nix"
---

# Nix

Prefer flake-native Nix over legacy invocations. Examples:

- `nix run nixpkgs#foo` over `nix-shell -p foo --run` or `nix-env -iA`
- `nix eval nixpkgs#attr --apply <fn>` over
  `nix eval --impure --expr 'with import <nixpkgs> {}; ...'`
- `nix shell nixpkgs#foo` over `nix-shell -p foo`
- `nix build .#pkg` over `nix-build`

Avoid overlays. Expose packages and modules as flake outputs with flake-parts,
and reference them through `self.` (e.g. `self.nixosModules.foo`) or `self'.`
(e.g. `self'.packages.foo`).

When embedding another language inside a plain Nix string, add a language hint
comment so that treesitter understands it.
