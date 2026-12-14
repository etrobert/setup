_: {
  flake.nixosModules.tailscale-exit-node =
    { config, ... }:
    {
      services.tailscale = {
        extraSetFlags = [ "--advertise-exit-node" ];
        extraUpFlags = [ "--advertise-exit-node" ];
      };

      # `--netfilter-mode=nodivert` leaves tailscale's own masquerade chain unhooked.
      networking.nat = {
        enable = true;
        internalInterfaces = [ config.services.tailscale.interfaceName ];
      };
    };
}
