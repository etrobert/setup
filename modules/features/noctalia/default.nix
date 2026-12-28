{ self, inputs, ... }:
let
  makeNoctalia =
    {
      pkgs,
      lib,
      vramWidget,
      idleLock,
    }:
    let
      # Called from perSystem and from the host module, so take the system from
      # the pkgs both of them already pass rather than from the caller.
      inherit (self.legacyPackages.${pkgs.stdenv.hostPlatform.system}) wrapPackage;

      plugins = ./plugins;

      # A path source is scanned for plugin directories, so pointing it at an
      # input hands noctalia the whole checkout: the store path then moves on
      # every upstream commit, to any of the hundred-odd plugins, and the
      # shell rebuilds although nothing it loads changed. Keep only the
      # plugins config.toml enables; the result is content-addressed, so it
      # only moves when one of them does.
      pluginSource =
        name: plugins:
        let
          root = toString inputs.${name};
          missing = builtins.filter (plugin: !builtins.pathExists "${root}/${plugin}") plugins;
        in
        assert lib.assertMsg (missing == [ ]) "${name}: ${toString missing} missing upstream";
        builtins.path {
          inherit name;
          path = root;
          filter = path: _type: dirOf path != root || builtins.elem (baseNameOf path) plugins;
        };

      # The directory of each id that config.toml enables from that source.
      official-plugins = pluginSource "noctalia-official-plugins" [ "bitwarden" ];
      community-plugins = pkgs.applyPatches {
        name = "noctalia-community-plugins";
        src = pluginSource "noctalia-community-plugins" [
          "claude-sessions"
          "github-prs"
        ];
        # Every pull request bumps the version in plugin.toml, so two to the same plugin conflict there.
        patches = map (
          patch:
          pkgs.runCommand (baseNameOf patch) { nativeBuildInputs = [ pkgs.patchutils ]; } ''
            filterdiff --exclude='*/plugin.toml' ${patch} > $out
          ''
        ) (lib.filesystem.listFilesRecursive ../../../patches/noctalia-dev/community-plugins);
      };

      wallpaper = ./saint-levant.jpg;

      palette = pkgs.fetchurl {
        name = "catppuccin-macchiato-blue.json";
        url = "https://raw.githubusercontent.com/noctalia-dev/community-palettes/ff2dd0e863c95ff72fc4f899b90618b6e295f615/Catppuccin%20Macchiato%20Blue/Catppuccin%20Macchiato%20Blue.json";
        hash = "sha256-nvuXhDoz8mIZWl81eksOZLWE4kqXJ3IJfarmkLYnwYA=";
      };

      endWidgets = [
        "temp"
        "cpu"
        "ram"
      ]
      ++ lib.optional vramWidget "vram"
      ++ [
        "download"
        "media"
        "tray"
        "notifications"
        "network"
        "bluetooth"
        "volume"
        "brightness"
        "battery"
        "etrobert/mouse-battery:bar"
        "power_profile"
        "etrobert/deploy-status:bar"
        "lfdominguez/claude-sessions:bar"
        "raycursive/github-prs:bar"
        "control-center"
        "workspaces"
        "session"
      ];

      laptopEndWidgets = lib.subtractLists [
        "lfdominguez/claude-sessions:bar"
        "raycursive/github-prs:bar"
      ] endWidgets;

      configHome = pkgs.runCommand "noctalia-config-home" { } ''
        mkdir -p $out/noctalia/palettes
        cp ${palette} $out/noctalia/palettes/catppuccin-macchiato-blue.json
        substitute ${./config.toml} $out/noctalia/config.toml \
          --replace-fail '@plugins@' '${plugins}' \
          --replace-fail '@official-plugins@' '${official-plugins}' \
          --replace-fail '@community-plugins@' '${community-plugins}' \
          --replace-fail '@wallpaper@' '${wallpaper}' \
          --replace-fail '@end-widgets@' '${builtins.toJSON endWidgets}' \
          --replace-fail '@laptop-end-widgets@' '${builtins.toJSON laptopEndWidgets}' \
          --replace-fail '@idle-lock@' '${lib.optionalString idleLock ''
            [idle.behavior.lock]
            enabled = true
            timeout = 300
          ''}'
      '';

      # Without --skip-ddc-checks, every ddcutil invocation re-runs a full display
      # detect, which dominates a brightness change: 0.50s vs 0.05s on the U3223QE.
      # noctalia builds its ddcutil argv in C++, so the flag is injected via PATH.
      fast-ddcutil = wrapPackage {
        package = pkgs.ddcutil;
        flags = [ "--skip-ddc-checks" ];

        # ddcutil shells out to uname; wrapPackage otherwise leaves it an empty PATH.
        runtimeInputs = [ pkgs.coreutils ];
      };
    in
    wrapPackage {
      package = pkgs.noctalia;

      env.NOCTALIA_CONFIG_HOME = configHome;

      # The launcher resolves desktop-entry Exec= against noctalia's own PATH.
      inheritPath = true;

      runtimeInputs = [
        fast-ddcutil
        pkgs.bitwarden-cli
        pkgs.solaar
      ];

      checks = [ "${pkgs.noctalia}/bin/noctalia config validate ${configHome}/noctalia" ];
    };
in
{
  perSystem =
    { pkgs, lib, ... }:
    {
      packages = self.lib.onlySupported {
        noctalia-wrapped = makeNoctalia {
          inherit pkgs lib;
          vramWidget = true;
          idleLock = true;
        };
      };
    };

  # The desktop shell: bar, launcher, notification centre and lock screen in one.
  flake.nixosModules.noctalia =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    {
      options.wrappers.noctalia.idleLock = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Whether the shell locks the session after five minutes idle. tower
          sets this false: it never leaves the flat, and its seat is the console
          for the services it runs.
        '';
      };

      config = {
        programs.noctalia = {
          enable = true;
          systemd.enable = true;

          # The module's default package is v5, a native binary with niri
          # support compiled in (compositors::niri::NiriRuntime, driven off
          # NIRI_SOCKET).
          package = makeNoctalia {
            inherit pkgs lib;
            vramWidget = config.gpu.hasVramStat;
            idleLock = config.wrappers.noctalia.idleLock;
          };

          recommendedServices.enable = true;
        };

        # GNOME Calendar saves times as UTC under the store-path TZDIR:
        # https://github.com/NixOS/nixpkgs/issues/474452
        systemd.user.services.noctalia.environment.TZDIR = "/etc/zoneinfo";

        # Lets solaar, run by the mouse-battery plugin, open the receiver.
        services.udev.packages = [ pkgs.logitech-udev-rules ];

        # bitwarden-cli ships for the bitwarden plugin.
        preservation.preserveAt."/persist".users.soft.directories = [
          ".config/Bitwarden CLI" # Login.
        ];
      };
    };
}
