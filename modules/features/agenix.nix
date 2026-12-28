{ inputs, ... }:
{
  flake =
    let
      agenixModule =
        sudo:
        {
          config,
          lib,
          pkgs,
          ...
        }:
        {
          # agenix decrypts with this host's keys, copied out so the CLI runs as the user.
          environment.systemPackages = [
            (pkgs.writeShellApplication {
              name = "agenix";
              inheritPath = false;
              runtimeInputs = [
                inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
                pkgs.coreutils
              ];
              text = ''
                identities=$(mktemp --directory)
                trap 'rm --recursive --force "$identities"' EXIT
                args=()
                # shellcheck disable=SC2043
                for path in ${lib.escapeShellArgs config.age.identityPaths}; do
                  identity="$identities/$(basename "$path")"
                  touch "$identity"
                  ${sudo} cp "$path" "$identity"
                  args+=(--identity "$identity")
                done
                agenix "''${args[@]}" "$@"
              '';
            })
          ];
        };
    in
    {
      nixosModules.agenix = agenixModule "/run/wrappers/bin/sudo";
      darwinModules.agenix = agenixModule "/usr/bin/sudo";
    };
}
