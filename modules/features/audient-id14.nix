_: {
  flake.nixosModules.audient-id14 =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.boot.kernelPackages) kernel;

      # Rebuilds only snd-usb-audio; installed under updates/, depmod prefers it over the in-tree module.
      snd-usb-audio = kernel.stdenv.mkDerivation {
        pname = "snd-usb-audio-audient-id14";
        inherit (kernel) version src;

        nativeBuildInputs = kernel.moduleBuildDependencies;

        unpackPhase = "tar --extract --file $src --strip-components 1 --wildcards '*/sound/usb'";

        # Not yet upstream: the iD14 MkII stalls the range query of its working input gain control.
        patches = [ ../../patches/torvalds/linux/audient-id14-input-gain.patch ];

        makeFlags = kernel.commonMakeFlags ++ [
          "-C"
          "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
          "M=$(PWD)/sound/usb"
        ];
        buildFlags = [ "modules" ];

        installPhase = ''
          install -D sound/usb/snd-usb-audio.ko $out/lib/modules/${kernel.modDirVersion}/updates/snd-usb-audio.ko
          ${lib.getExe pkgs.buildPackages.kmodigest} $out/lib/modules/${kernel.modDirVersion}/updates/snd-usb-audio.ko
        '';
      };
    in
    {
      boot.extraModulePackages = [ snd-usb-audio ];
    };
}
