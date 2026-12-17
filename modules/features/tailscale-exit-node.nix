_: {
  flake.nixosModules.tailscale-exit-node = _: {
    services.tailscale = {
      extraSetFlags = [ "--advertise-exit-node" ];
      extraUpFlags = [ "--advertise-exit-node" ];
    };

    # `--netfilter-mode=nodivert` never hooks tailscale's own masquerade chain, so NAT it here.
    networking.nat = {
      enable = true;
      enableIPv6 = true;
      internalInterfaces = [ "tailscale0" ];
    };
  };
}
