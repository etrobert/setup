_: {
  flake.nixosModules.radicale =
    { config, pkgs, ... }:
    let
      gitignore = pkgs.writeText "radicale-gitignore" ''
        .Radicale.*
        !.Radicale.props
      '';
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
          server.hosts = [ "0.0.0.0:${toString config.ports.radicale}" ];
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
          storage.hook = "git add --all && (git diff --cached --quiet || git -c user.name=%(actor)s -c user.email= commit --message %(request)s)";
        };
      };

      systemd.services.radicale = {
        path = [ pkgs.git ];
        preStart = /* bash */ ''
          cd /var/lib/radicale/collections
          git init --quiet
          install --mode=640 ${gitignore} .gitignore
        '';
      };
    };
}
