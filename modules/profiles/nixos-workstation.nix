_: {
  flake.nixosModules.nixos-workstation =
    {
      self,
      pkgs,
      lib,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) system;
    in
    {
      imports = [
        self.nixosModules.bluetooth
        self.nixosModules.boot-assessment
        self.nixosModules.chromium
        self.nixosModules.flatpak
        self.nixosModules.firefox
        self.nixosModules.zen-browser
        self.nixosModules.noctalia
        self.nixosModules.networkmanager
        self.nixosModules.agenix
        self.nixosModules.pimsync
        self.nixosModules.himalaya
        self.nixosModules.khal
        self.nixosModules.gnome-calendar
        self.nixosModules.darkman
        self.nixosModules.desktop-portal
        self.nixosModules.clipboard-sync
        self.nixosModules.float-on-title
        self.nixosModules.ntfy-desktop
        self.nixosModules.file-manager
        self.nixosModules.kanata
        self.nixosModules.dictation
        self.nixosModules.syncthing
        self.nixosModules.ssh-key
        self.nixosModules.atuin-login
        self.nixosModules.cursor
        self.nixosModules.samsung-t7
      ];

      documentation.doc.enable = false;

      dictation.server =
        let
          inherit (self.nixosConfigurations.tower.config) ports;
        in
        "http://tower:${toString ports.whisper-server}";

      # Never reboot under the user; the upgrade sends an ntfy notice instead.
      system.autoUpgrade.allowReboot = false;

      # Absorbs the cold tail when zram fills. The tiering rests on two nixpkgs
      # defaults meeting: zram's priority 5 over the kernel-assigned negative
      # one a swapDevice gets when priority is unset.
      swapDevices = [
        {
          device = "/swapfile";
          size = 32 * 1024;
        }
      ];

      services = {
        # Firmware updates from LVFS: fwupdmgr refresh / get-updates / update.
        # Lenovo publishes leod's system firmware there; MSI doesn't, so
        # tower's BIOS stays manual (M-Flash), but NVMe, UEFI dbx, and
        # peripheral updates still apply.
        fwupd.enable = true;

        # Media keys run bare `playerctl`, which otherwise picks the first player
        # alphabetically even when stopped; playerctld orders by activity.
        playerctld.enable = true;

        # Required for Spotify Connect to discover LAN devices (e.g. Sonos) via mDNS
        avahi = {
          enable = true;
          nssmdns4 = true;
          openFirewall = true;
        };

        # tuigreet login prompt on vt1, then launch Niri.
        greetd = {
          enable = true;
          # Stops boot log lines from drawing over the tuigreet UI: resets the
          # VT at greeter start, and wires greetd's stdio to tty1 so systemd
          # counts the console as owned and stops printing status to it.
          useTextGreeter = true;
          settings.default_session.command = "${lib.getExe pkgs.tuigreet} --time --user soft --asterisks --cmd niri-session";
        };
      };

      # Grants the seat user an ACL on /dev/i2c-*, which noctalia's ddcutil
      # brightness backend needs to reach external monitors over DDC/CI.
      hardware.i2c.enable = true;

      security.rtkit.enable = true;

      systemd.user.tmpfiles.rules =
        let
          userDirs = pkgs.writeText "user-dirs.dirs" ''
            XDG_PICTURES_DIR="$HOME/Pictures"
            XDG_VIDEOS_DIR="$HOME/Videos"
          '';
        in
        [
          "d %h/.local/share/contacts 0700 - - -"
          # Snapshot fails to save when these folders are undeclared.
          "L+ %h/.config/user-dirs.dirs - - - - ${userDirs}"
        ];

      # NixOS workstation packages
      environment.systemPackages =
        let
          customPackages = with self.packages.${system}; [
            audio-output-switcher
            birthdays
            lock-suspend
            ghostty-wrapped
            helium
            open-url
            travel
          ];

          externalPackages = with pkgs; [
            # GTK apps' icons; GTK looks up Adwaita when no theme is set.
            adwaita-icon-theme
            linuxPackages.cpupower
            ddcutil
            dmidecode
            freerdp # provides wlfreerdp
            kdePackages.okular
            loupe # image viewer
            mpv
            orca-slicer
            pavucontrol
            snapshot # camera app
            supersonic # navidrome client
            usbutils # provides lsusb
            # Drag-and-drop monitor layout over wlr-output-management
            wdisplays
            whatsapp-electron
            wl-clipboard
          ];

        in
        customPackages ++ externalPackages;

      environment = {
        etc."xdg/mimeapps.list".text = /* ini */ ''
          [Default Applications]
          # inode/* types describe filesystem objects rather than file
          # contents; inode/directory is what opening a folder resolves to.
          inode/directory=org.gnome.Nautilus.desktop
          x-scheme-handler/sgnl=signal.desktop
          x-scheme-handler/signalcaptcha=signal.desktop
          text/html=open-url.desktop
          x-scheme-handler/http=open-url.desktop
          x-scheme-handler/https=open-url.desktop
          x-scheme-handler/about=chromium-browser.desktop
          x-scheme-handler/unknown=chromium-browser.desktop
          application/pdf=chromium-browser.desktop
          image/avif=org.gnome.Loupe.desktop
          image/gif=org.gnome.Loupe.desktop
          image/heic=org.gnome.Loupe.desktop
          image/jpeg=org.gnome.Loupe.desktop
          image/png=org.gnome.Loupe.desktop
          image/svg+xml=org.gnome.Loupe.desktop
          image/webp=org.gnome.Loupe.desktop
          video/mp4=mpv.desktop
          video/quicktime=mpv.desktop
          video/webm=mpv.desktop
          video/x-matroska=mpv.desktop
        '';
      };

      preservation.preserveAt."/persist".users.soft.directories = [
        "work" # Unpushed work, and Claude Code's config.
        ".cache" # On disk rather than in the RAM-backed root.
        # The gh token, supersonic's password and Chromium's cookie key.
        ".local/share/keyrings"
        ".local/share/zoxide" # Directory history for z.
        ".local/share/direnv" # Allowed .envrc files.
        ".local/state/nvim" # Undo history, marks and registers.
        ".local/state/wireplumber" # Volumes and default audio devices.
        ".config/net.imput.helium" # Browser logins, tabs and extensions.
        ".config/Signal" # Re-linking drops this device's message history.
        ".config/whatsapp-electron" # Re-linking needs a phone QR scan.
        ".config/discord" # Login.
        ".config/spotify" # Login.
        ".config/notion-electron" # Login.
        ".local/share/TelegramDesktop" # Login.
        ".config/supersonic" # Server address; password is in the keyring.
        ".config/gh" # Account settings; the token itself is in the keyring.
        ".local/share/applications" # Launchers apps add, like Steam games and Chromium web apps.
        ".local/share/icons" # Those launchers' icons.
      ];

      programs.niri = {
        enable = true;
        package = self.packages.${system}.niri-wrapped;
      };

      # GNOME Calendar saves times as UTC under the store-path TZDIR:
      # https://github.com/NixOS/nixpkgs/issues/474452
      systemd.user.services.niri.environment.TZDIR = "/etc/zoneinfo";
    };
}
