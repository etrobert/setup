_: {
  flake.nixosModules.radicale =
    { config, ... }:
    {
      # Fixed: CalDAV clients are configured with it.
      ports.radicale = 5232;

      age.secrets.radicale-users = {
        owner = "radicale";
        file = ../../secrets/radicale-users.age;
      };

      services.radicale = {
        enable = true;
        settings = {
          server.hosts = [
            "0.0.0.0:${toString config.ports.radicale}"
            "[::]:${toString config.ports.radicale}"
          ];
          auth = {
            type = "htpasswd";
            htpasswd_filename = config.age.secrets.radicale-users.path;
            # Plain, so workstations can sync with the same secret.
            htpasswd_encryption = "plain";
          };
        };
      };

      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ config.ports.radicale ];
    };
}
