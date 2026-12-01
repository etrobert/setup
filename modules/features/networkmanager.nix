{ self, ... }:
{
  flake.nixosModules.networkmanager =
    { config, lib, ... }:
    let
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

      # envsubst leaves a missing PSK empty; fail after writing so the other networks still load.
      systemd.services.NetworkManager-ensure-profiles.postStart = lib.concatMapStrings (ssid: ''
        : "''${${pskVariable ssid}:?missing from secrets/wifi.age}"
      '') ssids;

      age.secrets.wifi.file = ../../secrets/wifi.age;
    };
}
