_: {
  flake.nixosModules.coredumpd-old-kernel =
    { config, lib, ... }:
    {
      # systemd 262's coredumpd needs Linux 6.19; on older kernels its skip fails systemd-coredump-register.
      # Crashes still go through systemd-coredump.socket.
      assertions = [
        {
          assertion =
            config.boot.isContainer || lib.versionOlder config.boot.kernelPackages.kernel.version "6.19";
          message = "Kernel is 6.19 or newer: drop the coredumpd-old-kernel feature.";
        }
      ];

      systemd.services.systemd-coredumpd.enable = false;
      systemd.services.systemd-coredump-register.enable = false;
    };
}
