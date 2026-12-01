_: {
  perSystem =
    { pkgs, self', ... }:
    {
      # The tank guard below works around systemd freezing PID 1 when it re-execs
      # with a stale CIFS mount (NixOS/nixpkgs#375376, systemd/systemd#39354),
      # audited against systemd 262. On the bump past it, re-check those issues:
      # if fixed, drop the guard and this assertion; otherwise raise the bound.
      packages.switch =
        assert pkgs.lib.assertMsg
          (!pkgs.stdenv.hostPlatform.isLinux || pkgs.lib.versionOlder pkgs.systemd.version "263")
          "systemd ${pkgs.systemd.version} exceeds the version the switch tank guard was audited against — see the comment in modules/pkgs/switch/default.nix";
        pkgs.writeShellApplication {
          name = "switch";
          # nh resolves sudo, env and itself from PATH, then as root spawns systemd-run from it
          runtimeInputs = [
            self'.packages.setuid-sudo
          ]
          ++ (with pkgs; [
            coreutils
            nh
            nix
          ])
          ++ pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux (
            with pkgs;
            [
              power-profiles-daemon
              systemd
              util-linux
            ]
          );
          inheritPath = false;
          text =
            /* bash */ ''
              flake="''${1:-github:etrobert/setup/deploy}"
            ''
            + (
              if pkgs.stdenv.hostPlatform.isLinux then
                /* bash */ ''
                  # Evaluation is CPU-bound and runs about twice as fast under the performance profile
                  boost=()
                  if systemctl is-active --quiet power-profiles-daemon; then
                    boost=(powerprofilesctl launch --profile performance --reason switch --)
                  fi

                  # A stale /mnt/tank CIFS mount freezes PID 1 when the switch re-execs
                  # systemd (NixOS/nixpkgs#375376); block only that combination.
                  if findmnt --noheadings --types cifs /mnt/tank > /dev/null; then
                    config="$flake#nixosConfigurations.$(uname --nodename).config"

                    current_systemd=$(realpath /run/current-system/systemd)
                    new_systemd=$("''${boost[@]}" nix eval --refresh --raw "$config.systemd.package.outPath")
                    current_conf=$(realpath /etc/systemd/system.conf)
                    new_conf=$("''${boost[@]}" nix eval --refresh --raw "$config.environment.etc.\"systemd/system.conf\".source")

                    if [ "$new_systemd" != "$current_systemd" ] || [ "$new_conf" != "$current_conf" ]; then
                      echo "switch: re-execs systemd while /mnt/tank is mounted; unmount first: sudo umount /mnt/tank" >&2
                      exit 1
                    fi
                  fi

                  "''${boost[@]}" nh os switch --refresh --show-activation-logs --print-build-logs "$flake"
                ''
              else
                /* bash */ ''
                  nh darwin switch --refresh --show-activation-logs --print-build-logs "$flake"
                ''
            );
        };
    };
}
