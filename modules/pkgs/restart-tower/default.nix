_: {
  perSystem =
    { pkgs, ... }:
    {
      packages.restart-tower = pkgs.writeShellApplication {
        name = "restart-tower";
        runtimeInputs = [ pkgs.curl ];
        inheritPath = false;
        # Under 30 s off, the board misses the power loss and stays off
        text = ''
          curl --silent --show-error --fail --max-time 10 \
            'http://192.168.0.20/rpc/Switch.Set?id=0&on=false&toggle_after=60'
          echo
          echo "tower's power is off for 60 s, then it boots: about 2 minutes in all"
        '';
      };
    };
}
