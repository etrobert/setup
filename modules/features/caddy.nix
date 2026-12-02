_: {
  flake.nixosModules.caddy = _: {
    services.caddy = {
      enable = true;
      openFirewall = true;
    };

    # Each boot would reissue every certificate; Let's Encrypt allows 5 a week.
    preservation.preserveAt."/persist".directories = [ "/var/lib/caddy" ];
  };
}
