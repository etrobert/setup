_: {
  flake.nixosModules.radicale =
    { config, ... }:
    let
      port = toString config.ports.radicale;
    in
    {
      # Fixed, for a reverse proxy configured outside this flake.
      ports.radicale = 5232;

      age.secrets.radicale-users = {
        owner = "radicale";
        file = ../../secrets/radicale-users.age;
      };

      services.radicale = {
        enable = true;
        settings = {
          server.hosts = [ "0.0.0.0:${port}" ];
          auth = {
            type = "htpasswd";
            htpasswd_filename = config.age.secrets.radicale-users.path;
            # Plain, so workstations can sync with the same secret.
            htpasswd_encryption = "plain";
          };
          sharing = {
            type = "csv";
            collection_by_map = true;
            permit_create_map = true;
          };
        };
      };

      # TLS: iOS sent no CalDAV credentials to the plaintext name.
      services.tsnsrv.services.dav = {
        toURL = "http://127.0.0.1:${port}";
        plaintext = false;
        listenAddr = ":443";
      };
    };
}
