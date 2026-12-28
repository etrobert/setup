{ self, ... }:
{
  flake.nixosModules.networkmanager =
    {
      config,
      lib,
      ...
    }:
    let
      ssids = [
        "soft"
        "iPhone de Zeus"
        "Vodafone-150C" # Vinni's
        "Freebox-4516DC" # Parents'
        "SFR_6408" # Romain's tattoo shop
        "Bbox-10B789E3" # Palo's place in Paris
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

      # envsubst leaves a missing PSK empty; fail after writing so the other networks still load.
      systemd.services.NetworkManager-ensure-profiles.postStart = lib.concatMapStrings (ssid: ''
        : "''${${pskVariable ssid}:?missing from secrets/wifi.age}"
      '') ssids;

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
