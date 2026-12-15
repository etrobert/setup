{
  self,
  inputs,
  ...
}:
{
  flake.nixosConfigurations.peira = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit self; };
    modules = [
      self.nixosModules.peira-configuration
      self.nixosModules.nixos-base
      self.nixosModules.base
      self.nixosModules.atuin-server
      self.nixosModules.radicale
      self.nixosModules.tailnet-services
      self.nixosModules.tailscale-exit-node
      inputs.agenix.nixosModules.default
    ];
  };
}
