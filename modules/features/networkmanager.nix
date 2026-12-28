_: {
  flake.nixosModules.networkmanager = _: {
    networking.networkmanager.enable = true;

    preservation.preserveAt."/persist".directories = [
      # DHCP leases: some routers only answer renewals of a known address.
      "/var/lib/NetworkManager"
      {
        # Networks joined by hand.
        directory = "/etc/NetworkManager/system-connections";
        # Hides SSIDs from other users, as NixOS's NetworkManager does.
        mode = "0700";
      }
    ];
  };
}
