_: {
  flake.nixosModules.audient-id14 = {
    # Not yet upstream: the iD14 MkII stalls the range query of its working input gain control.
    boot.kernelPatches = [
      {
        name = "audient-id14-input-gain";
        patch = ../../patches/torvalds/linux/audient-id14-input-gain.patch;
      }
    ];
  };
}
