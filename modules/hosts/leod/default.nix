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
      self.nixosModules.impermanence
      self.nixosModules.tank-mount
      self.nixosModules.ankama-launcher
      self.nixosModules.node-exporter
      self.nixosModules.nixos-workstation
      self.nixosModules.workstation
      self.nixosModules.nixos-base
      self.nixosModules.base
    ];
  };
}
