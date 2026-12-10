---
paths:
  - "modules/features/**"
  - "modules/pkgs/**"
---

# Per-host wrapper configuration

`perSystem.packages.<name>` is keyed by system, so tower and leod — both
x86_64-linux — cannot get different builds from it. A package that must differ
per host becomes a feature under `modules/features/`, alongside `darkman`:

- The file owns both halves: `perSystem.packages.<name>-wrapped` (every variant,
  so each stays a `nix build .#` target) and `flake.nixosModules.<name>`.
- `flake.nixosModules.<name>` **is the feature "this host has \<name\>"**, not a
  handle on a package. It installs what it owns — `environment.systemPackages`,
  or `programs.<name>.package` where the consuming module has one — choosing the
  variant from the host's config. Importing it is what enables it; there is no
  separate `enable`.
- A wrapper only becomes a feature if it varies per host, or already owns
  services or config like `darkman`. Everything else stays a plain
  `perSystem.packages.<name>` under `modules/pkgs/`; most do.
- Host-facing knobs are options the feature declares:
  `wrappers.git.genCommitMsg`, `wrappers.niri.liveConfig`. A knob read by more
  than one feature becomes a declaration at the `modules/` root instead —
  `gpu.hasAv1Decode` serves firefox and zen.
- A feature imported from a profile shared with darwin (`base.nix`) defines its
  module in a `let` and exports it as both `nixosModules` and `darwinModules`;
  flake-parts stamps a class on each, so one value cannot serve both. `git` is
  the only such case.

Moving a package into a feature reorders `environment.systemPackages`, so the
host toplevel hash changes while nothing rebuilds. Check that with a closure
diff: only `system-path`, `etc`, `activate` and unit derivations should differ.
