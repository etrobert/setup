_: {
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
            ExecStart = lib.getExe pkgs.wluma;
            Restart = "always";
          };
        };

        # The brightness learned from every manual adjustment.
        preservation.preserveAt."/persist".users.soft.directories = [ ".local/state/wluma" ];
      };
    };
}
