_: {
  flake.nixosModules.caddy = _: {
    services.caddy = {
      enable = true;
      openFirewall = true;
    };

    # Otherwise each boot reissues every certificate; Let's Encrypt allows 5/week.
    preservation.preserveAt."/persist".directories = [ "/var/lib/caddy" ];
  };
}
