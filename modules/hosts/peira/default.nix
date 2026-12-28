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
      self.nixosModules.diablerie
      self.nixosModules.tailnet-services
      self.nixosModules.ntfy-server
      self.nixosModules.radarr
      self.nixosModules.sonarr
      self.nixosModules.seerr
      self.nixosModules.jellyfin
    ];
  };
}
