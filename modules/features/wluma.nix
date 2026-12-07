{ self, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    {
      packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        wluma =
          assert lib.assertMsg (lib.versionOlder pkgs.wluma.version "5.0.4")
            "nixpkgs has wluma ${pkgs.wluma.version}: drop this override";
          pkgs.wluma.overrideAttrs (
            old:
            let
              version = "5.0.4";
              src = pkgs.fetchFromGitHub {
                owner = "max-baz";
                repo = "wluma";
                tag = version;
                hash = "sha256-74DUlFkLK4RncESgKTmUfLH6aZPnDPzrISpJ8OKc0sg=";
              };
            in
            {
              inherit version src;
              cargoDeps = pkgs.rustPlatform.fetchCargoVendor {
                inherit src;
                hash = "sha256-SQwtziGI8/RLynrj6dqTsqqmBlYFU/wfnBfrkyiYK0k=";
              };
              buildInputs = old.buildInputs ++ [ pkgs.pipewire ];
            }
          );
      };
    };

  flake.nixosModules.wluma =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      configHome = pkgs.linkFarm "wluma-config" {
        "wluma/config.toml" = (pkgs.formats.toml { }).generate "config.toml" {
          als.webcam.video = 0;
          idle.enabled = false;
          # Gamma control is exclusive, and noctalia's night light holds it.
          output.ddcutil = map (name: {
            inherit name;
            gamma = false;
          }) config.wluma.outputs;
        };
      };
    in
    {
      options.wluma.outputs = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        description = "Connector names of the host's screens, such as eDP-1.";
      };

      config = {
        systemd.user.services.wluma = {
          description = "Learn and set screen brightness";
          wantedBy = [ "graphical-session.target" ];
          partOf = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          environment.XDG_CONFIG_HOME = "${configHome}";
          serviceConfig = {
            ExecStart = lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.wluma;
            Restart = "always";
          };
        };

        # The brightness learned from every manual adjustment.
        preservation.preserveAt."/persist".users.soft.directories = [ ".local/state/wluma" ];
      };
    };
}
