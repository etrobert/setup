_: {
  perSystem =
    { pkgs, self', ... }:
    {
      packages.btop-wrapped = self'.legacyPackages.wrapPackage {
        # the rocm variant can dlopen ROCm SMI at runtime, which btop
        # needs to monitor AMD GPUs; ROCm only builds for x86_64-linux
        package = if pkgs.stdenv.hostPlatform.system == "x86_64-linux" then pkgs.btop-rocm else pkgs.btop;

        flags = [ "--update 1000" ];
      };
    };
}
