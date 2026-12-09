_:
let
  mosh =
    pkgs:
    pkgs.mosh.overrideAttrs (old: {
      # Faint (SGR 2) text: https://github.com/mobile-shell/mosh/pull/1404 rebased onto 1.4.0.
      patches = old.patches or [ ] ++ [ ./faint.patch ];
    });
in
{
  flake.nixosModules.mosh =
    { pkgs, ... }:
    {
      programs.mosh = {
        enable = true;
        package = mosh pkgs;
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
      environment.systemPackages = [ (mosh pkgs) ];
    };
}
