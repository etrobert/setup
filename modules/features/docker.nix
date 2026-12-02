_: {
  flake.nixosModules.docker = _: {
    # Docker daemon, for running containers (e.g. the nixos/nix image to get an
    # interactive Nix environment on machines without Nix).
    virtualisation.docker = {
      enable = true;
      # Unused images and build cache otherwise grow without bound.
      autoPrune.enable = true;
    };
    users.users.soft.extraGroups = [ "docker" ];

    # Images, build cache and volumes: far too big for a RAM-backed root.
    preservation.preserveAt."/persist".directories = [
      {
        directory = "/var/lib/docker";
        mode = "0710";
      }
    ];
  };
}
