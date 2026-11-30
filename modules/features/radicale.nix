_: {
  flake.nixosModules.radicale =
    { config, ... }:
    let
      address = "127.0.0.1:${toString config.ports.radicale}";
    in
    {
      ports.radicale = "auto";

      age.secrets.radicale-users = {
        owner = "radicale";
        file = ../../secrets/radicale-users.age;
      };

      services.radicale = {
        enable = true;
        settings = {
          # Loopback only, for tsnsrv.
          server.hosts = [ address ];
          auth = {
            type = "htpasswd";
            htpasswd_filename = config.age.secrets.radicale-users.path;
            # Plain, so workstations can sync with the same secret.
            htpasswd_encryption = "plain";
          };
        };
      };

      # TLS: iOS sent no CalDAV credentials to the plaintext name.
      services.tsnsrv.services.dav = {
        toURL = "http://${address}";
        plaintext = false;
        listenAddr = ":443";
      };
    };
}
