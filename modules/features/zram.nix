_: {
  flake.nixosModules.zram = _: {
    zramSwap = {
      enable = true;
      # An unused zram costs ~0.1% of its size, and pages compress ~3:1.
      memoryPercent = 100;
    };

    boot.kernel.sysctl = {
      # zram is ~10x faster than the SSD; vm.rst's 200x/(1+x) gives ~180.
      "vm.swappiness" = 180;
      # Readahead only decompresses pages that may never be used.
      "vm.page-cluster" = 0;
      # Wakes kswapd earlier so allocation bursts don't stall in direct reclaim.
      "vm.watermark_scale_factor" = 125;
      # Fragmentation boosts would churn pages through zram.
      "vm.watermark_boost_factor" = 0;
    };
  };
}
