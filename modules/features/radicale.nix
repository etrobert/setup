{ self, ... }:
{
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
            # Lets each user pick their own name and color for a calendar shared with them.
            permit_properties_overlay = true;
          };
          storage.hook = "git add --all && if ! git diff --cached --quiet; then git -c user.name=%(actor)s -c user.email= commit --message %(request)s && calendar-notify; fi";
        };
      };

      systemd.services.radicale = {
        path = [
          pkgs.git
          self.packages.${pkgs.stdenv.hostPlatform.system}.calendar-notify
        ];
        serviceConfig.LoadCredential = "ntfy-password:${config.age.secrets.ntfy-password.path}";
        preStart = /* bash */ ''
          cd /var/lib/radicale/collections
          git init --quiet
          cat ${gitignore} > .gitignore
        '';
      };
    };
}
