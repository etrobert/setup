_: {
  flake.nixosModules.mpv =
    { pkgs, ... }:
    {
      defaultApps = [ pkgs.mpv ];
    };
}
