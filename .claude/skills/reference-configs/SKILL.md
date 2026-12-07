---
name: reference-configs
description:
  Lists the curated Nix and dotfiles configurations to read first for examples.
  Use when designing or restructuring something in this repo and wanting to
  compare against other people's configs — flake-parts layout, wrapped programs,
  features and profiles, secrets, or a specific tool's config — before surveying
  GitHub at large.
---

# Reference configurations

Other people's configs worth reading for examples. Clone into
`~/.cache/explore/` when consulting them.

- <https://github.com/etrobert/surma-nixenv> — private mirror of surma's
  `nixenv`, taken down upstream; the closest architectural twin:
  `modules/features/` one file per capability plus `profiles/` per platform,
  spanning Darwin, NixOS, Home Manager and Android. Also packages `claude-code`
  and a Home Assistant CLI. Hyprland desktop.
- <https://github.com/Goxore/nixconf> — flake-parts config whose
  `wrappedPrograms/` tree is the direct analogue of `*-wrapped`, including
  wrappers for niri, noctalia and neovim. Each wrapper is a module
  (`flake.wrappers.<name>` importing `wlib.modules.default`) built on
  <https://github.com/BirdeeHub/nix-wrapper-modules> — a different approach from
  this repo's hand-rolled `writeShellApplication` wrappers, and worth comparing
  against. <https://github.com/vimjoyer/nixconf> is the same config under the
  author's YouTube-channel name but lags a few months behind — read
  `Goxore/nixconf`. His per-topic demo repos (e.g. `modularize-video`,
  `flake-parts-wrapped-template`) are minimal worked examples.
- <https://github.com/Mic92/dotfiles> — same top-level shape as this repo
  (`darwinModules`/`nixosModules`/`machines`/`pkgs`/`checks`) at a much larger
  scale, by a nix-community maintainer active on harmonia. Secrets are sops.
- <https://github.com/paalwilliams/dotfiles> — Paal Williams' non-Nix dotfiles:
  fish, nvim, tmux, alacritty, karabiner and a `claude` directory.
- Victor Schubert — no public dotfiles; his projects are on
  <https://git.sr.ht/~schube> and his writing on <https://schu.be>.
