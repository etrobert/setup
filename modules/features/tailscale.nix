_:
let
  commonModule = _: {
    age.secrets.tailscale-authkey.file = ../../secrets/tailscale-authkey.age;

    services.tailscale.enable = true;
  };
in
{
  flake.nixosModules.tailscale =
    { config, ... }:
    let
      flags = [
        # Let the local user drive tailscale without sudo (e.g. `tailscale file get`).
        "--operator=soft"

        # `on` jumps to ts-input ahead of nixos-fw and accepts everything on
        # tailscale0, so the interfaces.tailscale0 allow-lists never applied.
        # Taildrop is unaffected: tailscaled serves the peer API in its own
        # netstack before packets reach the tun device.
        "--netfilter-mode=nodivert"
      ];
    in
    {
      imports = [ commonModule ];

      services.tailscale = {
        authKeyFile = config.age.secrets.tailscale-authkey.path;
        extraSetFlags = flags;

        # `tailscale up` resets every non-default pref it does not mention, so
        # re-auth aborts unless the flags set above are repeated here.
        extraUpFlags = flags;
      };
    };

  flake.darwinModules.tailscale =
    { config, pkgs, ... }:
    {
      imports = [ commonModule ];

      # The darwin tailscale module has no authKeyFile.
      environment.systemPackages = [
        (pkgs.writeShellApplication {
          name = "tailscale-up";
          inheritPath = false;
          runtimeInputs = [ pkgs.tailscale ];
          text = "tailscale up --auth-key file:${config.age.secrets.tailscale-authkey.path}";
        })
      ];
    };
}
