_: {
  flake.nixosModules.ssh-key =
    { config, ... }:
    {
      age.secrets.ssh-key = {
        file = ../../secrets/ssh-soft-${config.networking.hostName}.age;
        owner = "soft";
      };

      # Not linked into ~/.ssh: agenix would create the directory as root.
      programs.ssh.extraConfig = ''
        Host *
          IdentityFile ${config.age.secrets.ssh-key.path}
      '';
    };
}
