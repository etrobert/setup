_: {
  flake.nixosModules.mosh = _: {
    programs.mosh = {
      enable = true;
      # Its default opens the range on every interface.
      openFirewall = false;
    };

    # mosh-server's default range.
    networking.firewall.interfaces.tailscale0.allowedUDPPortRanges = [
      {
        from = 60000;
        to = 61000;
      }
    ];
  };

  flake.darwinModules.mosh =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.mosh ];
    };
}
