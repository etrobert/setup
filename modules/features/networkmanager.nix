{ self, ... }:
{
  flake.nixosModules.networkmanager =
    { config, lib, ... }:
    {
      networking.networkmanager = {
        enable = true;
        ensureProfiles = {
          environmentFiles = [ config.age.secrets.wifi.path ];

          profiles =
            lib.genAttrs
              [
                "soft"
                "iPhone de Zeus"
                "Vodafone-150C" # Vinni's
              ]
              (ssid: {
                connection = {
                  id = ssid;
                  type = "wifi";
                };
                wifi.ssid = ssid;
                wifi-security = {
                  key-mgmt = "wpa-psk";
                  psk = "$WIFI_PSK_" + self.lib.toScreamingSnakeCase ssid;
                };
              });
        };
      };

      age.secrets.wifi.file = ../../secrets/wifi.age;
    };
}
