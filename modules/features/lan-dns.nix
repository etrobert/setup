_: {
  flake.nixosModules.lan-dns =
    { config, lib, ... }:
    {
      options.services.lanDns = {
        enable = lib.mkEnableOption "LAN DNS forwarding via dnsmasq";
        interface = lib.mkOption {
          type = lib.types.str;
          default = "end0";
          description = "LAN interface to listen on";
        };
      };

      config = lib.mkIf config.services.lanDns.enable {
        services.dnsmasq = {
          enable = true;
          settings = {
            interface = config.services.lanDns.interface;
            bind-dynamic = true;
            no-resolv = true;
            server = [
              # This host resolves through dnsmasq too, so tailnet names need MagicDNS.
              "/tailcab4c0.ts.net/100.100.100.100"
              "1.1.1.1"
              "9.9.9.9"
            ];
          };
        };

        networking.firewall.interfaces.${config.services.lanDns.interface} = {
          allowedTCPPorts = [ 53 ];
          allowedUDPPorts = [ 53 ];
        };
      };
    };
}
