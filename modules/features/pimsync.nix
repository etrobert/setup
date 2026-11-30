_: {
  perSystem =
    { pkgs, self', ... }:
    {
      packages.pimsync-wrapped =
        let
          configFile = pkgs.writeText "pimsync.conf" ''
            status_path "~/.local/share/pimsync/status/"

            storage contacts_icloud {
              type carddav
              url https://contacts.icloud.com
              username etiennerobert33@gmail.com
              interval 30
              password {
                cmd cat /run/agenix/apple-pimsync-password
              }
            }

            storage contacts_local {
              type vdir/vcard
              path ~/.local/share/contacts/
              fileext vcf
              interval 30
            }

            pair contacts {
              storage_a contacts_local
              storage_b contacts_icloud
              collections all
            }

            storage calendars_radicale {
              type caldav
              url https://dav.tailcab4c0.ts.net
              username soft
              password {
                cmd sed --quiet s/^soft://p /run/agenix/radicale-users
              }
            }

            storage calendars_local {
              type vdir/icalendar
              path ~/.local/share/calendars/
              fileext ics
            }

            pair calendars {
              storage_a calendars_local
              storage_b calendars_radicale
              collections all
            }
          '';

          # iCloud lists its address book as `…/card`, which libdav fails to match against `…/card/`.
          pimsync = pkgs.pimsync.overrideAttrs {
            postPatch = ''
              substituteInPlace "$cargoDepsCopy"/source-registry-0/libdav-0.11.1/src/dav/mod.rs \
                --replace-fail 'if href == collection_href {' \
                  "if href.trim_end_matches('/') == collection_href.trim_end_matches('/') {"
            '';
          };
        in
        self'.legacyPackages.wrapPackage {
          package = pimsync;
          flags = [ "-c ${configFile}" ];
          # The config's `password { cmd … }` is spawned via execvp, so its tools have
          # to be on the wrapper's PATH.
          runtimeInputs = with pkgs; [
            coreutils
            gnused
          ];
        };
    };

  flake.nixosModules.pimsync =
    {
      self,
      pkgs,
      lib,
      ...
    }:
    let
      pimsync = self.packages.${pkgs.stdenv.hostPlatform.system}.pimsync-wrapped;
    in
    {
      age.secrets.apple-pimsync-password = {
        owner = "soft";
        file = ../../secrets/apple-pimsync-password.age;
      };

      age.secrets.radicale-users = {
        owner = "soft";
        file = ../../secrets/radicale-users.age;
      };

      environment.systemPackages = [ pimsync ];

      systemd.user.tmpfiles.rules = [ "d %h/.local/share/calendars 0700 - - -" ];

      systemd.user.services.pimsync = {
        description = "pimsync calendar and contacts synchronization";
        after = [ "run-agenix.d.mount" ];
        wantedBy = [ "default.target" ];
        unitConfig.ConditionUser = "!@system";
        serviceConfig = {
          Type = "simple";
          ExecStart = "${lib.getExe pimsync} -v info daemon";
          # Initialisation errors, such as DNS not up yet at boot, exit the daemon.
          Restart = "on-failure";
          RestartSec = 30;
        };
      };
    };
}
