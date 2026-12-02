# Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ self, ... }:
{
  flake.nixosModules.tower-configuration =
    { config, pkgs, ... }:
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
        syncthing-cert.file = ../../../secrets/syncthing-tower-cert.age;
        syncthing-key.file = ../../../secrets/syncthing-tower-key.age;
        ssh-key = {
          file = ../../../secrets/ssh-soft-tower.age;
          owner = "soft";
        };
      };

      # Not linked into ~/.ssh: agenix would create the directory as root.
      programs.ssh.extraConfig = "IdentityFile ${config.age.secrets.ssh-key.path}";

      boot = {
        loader = {
          systemd-boot = {
            enable = true;
            # The UEFI shell's name for the Windows ESP; `map -c` in the shell lists them.
            windows."11".efiDeviceHandle = "FS1";
          };
          efi.canTouchEfiVariables = true;
        };

        # Runtime resume can wedge the RX 9070 XT's SMU and hang the machine.
        kernelParams = [ "amdgpu.runpm=0" ];
      };

      # Kept whole until its own keep list replaces this (#1896).
      preservation.preserveAt."/persist".directories = [ "/home" ];

      networking.hostName = "tower";

      time.timeZone = "Europe/Berlin";

      services = {
        claude-warmup.enable = true;

        sunshine = {
          enable = true;
          openFirewall = true;
          # Default portal capture waits on a share dialog on tower's own screen
          settings.capture = "wlr";
        };

        # Keeps the device ID pinned in syncthing-settings.nix across reinstalls.
        syncthing = {
          cert = config.age.secrets.syncthing-cert.path;
          key = config.age.secrets.syncthing-key.path;
        };
      };

      wrappers.noctalia.idleLock = false;

      autoBrightness = {
        day = 90;
        night = 0;
      };

      # Keep the Dell driven while it is off, so Sunshine has an output to stream
      hardware.display = {
        edid.linuxhw.U3223QE = [ "42AED6315310" ];
        outputs."DP-2" = {
          edid = "U3223QE.bin";
          mode = "e";
        };
      };

      networking.networkmanager = {
        # Keep tower single-homed on the motherboard NIC; a second IP on the same
        # /24 intermittently broke Home Assistant's zeroconf startup. See #281.
        unmanaged = [
          "type:wifi"
          "mac:c8:4b:d6:ce:4e:78" # monitor's built-in USB ethernet adapter
        ];

        # Static IP on the motherboard NIC so the link survives the monitor (and its
        # USB ethernet adapter) being turned off. DNS points at pi for split-horizon
        # resolution of internal *.etiennerobert.com names. Matched by MAC so that
        # an interface rename cannot detach it.
        ensureProfiles.profiles."lan-static" = {
          connection = {
            id = "lan-static";
            type = "ethernet";
          };

          ethernet.mac-address = "34:5a:60:e1:da:11";

          ipv4 = {
            method = "manual";
            address1 = "192.168.0.10/24,192.168.0.1";

            # Second address for LAN clients (published by pi's split-horizon
            # DNS): the Vodafone Station drops LAN-side traffic from WiFi clients
            # to .10 on the port-forwarded ports (80/443), but the filter is keyed
            # to the forward's target IP, so the same services on .11 pass. Keep
            # the port forwards themselves pointing at .10.
            address2 = "192.168.0.11/24";

            dns = "192.168.0.18;";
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
