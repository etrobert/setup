{
  self,
  inputs,
  ...
}:
{
  flake.nixosConfigurations.pi = self.lib.nixosSystem {
    specialArgs = { inherit self; };
    system = "aarch64-linux";
    modules = [
      self.nixosModules.pi-configuration
      self.nixosModules.nixos-base
      self.nixosModules.base
      self.nixosModules.node-exporter
      self.nixosModules.wall-display
      self.nixosModules.syncthing
      self.nixosModules.atuin-login
      inputs.agenix.nixosModules.default
    ];
  };
}
