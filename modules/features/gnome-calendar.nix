_: {
  flake.nixosModules.gnome-calendar =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.gnome-calendar ];

      services.gnome.evolution-data-server.enable = true;

      # The CalDAV accounts added in GNOME Calendar; their passwords are in the keyring.
      preservation.preserveAt."/persist".users.soft.directories = [ ".config/evolution" ];
    };
}
