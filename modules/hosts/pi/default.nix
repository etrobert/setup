{
  self,
  inputs,
  ...
}:
{
  flake.nixosConfigurations.pi = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit self; };
    modules = [
      self.nixosModules.pi-configuration
      self.nixosModules.nixos-base
      self.nixosModules.base
      self.nixosModules.node-exporter
      self.nixosModules.wall-display
      self.nixosModules.syncthing
      self.nixosModules.atuin-login
      self.nixosModules.tailscale-exit-node
      inputs.agenix.nixosModules.default
    ];
  };
}
