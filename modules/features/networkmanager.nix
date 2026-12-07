{ self, ... }:
{
  flake.nixosModules.networkmanager =
    {
      config,
      lib,
      pkgs,
      modulesPath,
      ...
    }:
    let
      ini = pkgs.formats.ini { };
      ssids = [
        "soft"
        "iPhone de Zeus"
        "Vodafone-150C" # Vinni's
      ];
      pskVariable = ssid: "WIFI_PSK_" + self.lib.toScreamingSnakeCase ssid;
    in
    {
      networking.networkmanager = {
        enable = true;
        ensureProfiles = {
          environmentFiles = [ config.age.secrets.wifi.path ];

          profiles = lib.genAttrs ssids (ssid: {
            connection = {
              id = ssid;
              type = "wifi";
            };
            wifi.ssid = ssid;
            wifi-security = {
              key-mgmt = "wpa-psk";
              psk = "$" + pskVariable ssid;
            };
          });
        };
      };

      systemd.services.NetworkManager-ensure-profiles = {
        # nixpkgs writes the profiles after NetworkManager starts, so they miss its startup and
        # network-online.target is reached before their devices are up.
        after = lib.mkForce [ ];
        before = [ "NetworkManager.service" ];
        script = lib.mkForce (
          ''
            mkdir -p /run/NetworkManager/system-connections
          ''
          + lib.concatStrings (
            lib.mapAttrsToList (name: profile: ''
              ${lib.getExe pkgs.envsubst} -i ${ini.generate (lib.escapeShellArg name) profile} > /run/NetworkManager/system-connections/${lib.escapeShellArg name}.nmconnection
            '') config.networking.networkmanager.ensureProfiles.profiles
          )
          + ''
            if systemctl is-active --quiet NetworkManager; then
              ${config.networking.networkmanager.package}/bin/nmcli connection reload
            fi
          ''
        );

        # envsubst leaves a missing PSK empty; fail after writing so the other networks still load.
        postStart = lib.concatMapStrings (ssid: ''
          : "''${${pskVariable ssid}:?missing from secrets/wifi.age}"
        '') ssids;
      };

      assertions = [
        {
          assertion = lib.hasInfix ''after = [ "NetworkManager.service" ];'' (
            builtins.readFile (modulesPath + "/services/networking/networkmanager.nix")
          );
          message = "nixpkgs changed NetworkManager-ensure-profiles ordering — check whether the override in modules/features/networkmanager.nix is still needed";
        }
      ];

      age.secrets.wifi.file = ../../secrets/wifi.age;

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
