_: {
  flake.nixosModules.boot-assessment =
    { config, lib, ... }:
    lib.mkIf config.boot.loader.systemd-boot.enable {
      # A new generation that never reaches boot-complete.target is skipped after three tries.
      boot.loader.systemd-boot.bootCounting.enable = true;

      # A boot stuck in a loop never reboots by itself, so it would never use up its tries.
      systemd.targets.boot-complete.unitConfig = {
        JobTimeoutSec = "10min";
        JobTimeoutAction = "reboot-force";
      };
    };
}
