{
  self,
  inputs,
  ...
}:
{
  flake.nixosConfigurations.leod = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit self; };
    modules = [
      self.nixosModules.leod-configuration
      self.nixosModules.tank-mount
      self.nixosModules.wifi-networks
      self.nixosModules.ankama-launcher
      self.nixosModules.heroic
      self.nixosModules.steam
      self.nixosModules.nixos-workstation
      self.nixosModules.workstation
      self.nixosModules.nixos-base
      self.nixosModules.base
    ];
  };
}
