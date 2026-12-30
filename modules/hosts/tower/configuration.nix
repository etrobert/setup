# Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ self, ... }:
{
  flake.nixosModules.tower-configuration =
    { pkgs, ... }:
    {
      imports = [
        self.nixosModules.tower-hardware
      ];

      environment.systemPackages = with self.packages.${pkgs.stdenv.hostPlatform.system}; [
        beets-wrapped
        c411
      ];

      age.secrets = {
        c411-api-key = {
          file = ../../../secrets/c411-api-key.age;
          owner = "soft";
        };
        a1-access-code = {
          file = ../../../secrets/a1-access-code.age;
          owner = "soft";
        };
      };

      boot = {
        loader = {
          systemd-boot = {
            enable = true;
            windows."11" = {
              # The UEFI shell's name for the Windows ESP; `map -c` in the shell lists them.
              efiDeviceHandle = "FS1";
              # Sorts above the "nixos" entries.
              sortKey = "a_windows";
            };
          };
          efi.canTouchEfiVariables = true;
        };

        # Runtime resume can wedge the RX 9070 XT's SMU and hang the machine.
        kernelParams = [ "amdgpu.runpm=0" ];

        # The iD14 MkII stalls the range query of its working input gain control.
        # Sent upstream: https://lore.kernel.org/all/20261211-id14-input-gain-v1-1-88049e593f6c@gmail.com/
        kernelPatches = [
          {
            name = "audient-id14-input-gain";
            patch = ../../../patches/torvalds/linux/audient-id14-input-gain.patch;
          }
        ];
      };

      networking.hostName = "tower";

      time.timeZone = "Europe/Berlin";

      wrappers.noctalia.idleLock = false;

      # The RX 9070 XT.
      gpu.computeDevice = "1002:7550";

      networking.networkmanager = {
        # Keep tower single-homed on the motherboard NIC; a second IP on the same
        # /24 intermittently broke Home Assistant's zeroconf startup. See #281.
        unmanaged = [
          "type:wifi"
          "mac:c8:4b:d6:ce:4e:78" # monitor's built-in USB ethernet adapter
        ];

        # Fixed address for the router's IPv4 port forwards.
        ensureProfiles.profiles."lan-static" = {
          connection = {
            id = "lan-static";
            type = "ethernet";
            # The NIC appears after NetworkManager starts; without this, network-online.target is reached before it.
            wait-device-timeout = 30000;
          };

          ipv4 = {
            method = "manual";
            address1 = "192.168.0.10/24,192.168.0.1";

            # Otherwise DNS only arrives with the IPv6 router advertisement, after boot services start.
            dns = "192.168.0.1";
          };

          ipv6 = {
            method = "auto";

            # The router's IPv6 host exposure opens a temporary address instead of the one in DNS.
            ip6-privacy = 0;
          };
        };
      };

      # This value determines the NixOS release from which the default
      # settings for stateful data, like file locations and database versions
      # on your system were taken. It‘s perfectly fine and recommended to leave
      # this value at the release version of the first install of this system.
      # Before changing this value read the documentation for this option
      # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
      system.stateVersion = "25.11"; # Did you read the comment?
    };
}
