_: {
  flake.nixosModules.loupe =
    { pkgs, ... }:
    {
      defaultApps = [ pkgs.loupe ];
    };
}
