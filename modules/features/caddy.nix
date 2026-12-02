_: {
  flake.nixosModules.caddy = _: {
    services.caddy = {
      enable = true;
      openFirewall = true;
    };

    # Certificates; reissuing at every boot hits Let's Encrypt's rate limits.
    preservation.preserveAt."/persist".directories = [
      {
        directory = "/var/lib/caddy";
        user = "caddy";
        group = "caddy";
      }
    ];
  };
}
