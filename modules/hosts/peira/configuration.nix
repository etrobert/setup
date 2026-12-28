_: {
  flake.nixosModules.peira-configuration =
    { config, ... }:
    {
      boot.isNspawnContainer = true;
      nixpkgs.hostPlatform = "x86_64-linux";

      networking = {
        hostName = "peira";
        # The host configures the container's interface.
        useDHCP = false;
        # The host's resolv.conf, copied at start, is empty when it boots before its DHCP lease.
        useHostResolvConf = false;
        # Quad9 and Mullvad answer REFUSED to daddy's address.
        nameservers = [
          "1.1.1.1"
          "1.0.0.1"
        ];
        # The container's host runs the torrent client.
        hosts."10.233.1.1" = [ "torrents" ];
        # The container's host serves these publicly.
        firewall.interfaces.eth0.allowedTCPPorts = [
          config.ports.radicale
          config.ports.diablerie
          config.ports.ntfy
          config.ports.seerr
          8096 # Jellyfin
        ];
      };

      # Radarr and Sonarr search it.
      age.secrets.c411-api-key = {
        file = ../../../secrets/c411-api-key.age;
        owner = "soft";
      };

      # The store is the host's, read-only here; nixpkgs sets NIX_REMOTE for shells only.
      nix.settings.store = "daemon";

      # The container's host runs the shared music services.
      services.tsnsrv.services = {
        lidarr.toURL = "http://10.233.1.1:8686";
        soulseek.toURL = "http://10.233.1.1:5030";
        torrents.toURL = "http://10.233.1.1:9091";
      };

      # Their names still belong to the old host.
      systemd.services = {
        tsnsrv-radarr.enable = false;
        tsnsrv-sonarr.enable = false;
        tsnsrv-seerr.enable = false;
      };

      system.stateVersion = "26.11";
    };
}
