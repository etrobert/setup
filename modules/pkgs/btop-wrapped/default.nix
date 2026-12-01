_: {
  perSystem =
    { pkgs, self', ... }:
    {
      packages.btop-wrapped = self'.legacyPackages.wrapPackage {
        # the rocm variant can dlopen ROCm SMI at runtime, which btop
        # needs to monitor AMD GPUs
        package = if pkgs.stdenv.hostPlatform.isLinux then pkgs.btop-rocm else pkgs.btop;

        flags = [ "--update 1000" ];
      };
    };
}
