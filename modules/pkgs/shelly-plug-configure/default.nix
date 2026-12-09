_: {
  perSystem =
    { pkgs, ... }:
    {
      packages.shelly-plug-configure = pkgs.writeShellApplication {
        name = "shelly-plug-configure";
        runtimeInputs = [
          pkgs.curl
          pkgs.jq
        ];
        inheritPath = false;
        text = builtins.readFile ./shelly-plug-configure.sh;
      };
    };
}
