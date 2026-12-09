{
  self,
  inputs,
  ...
}:
let
  inherit (inputs) agenix;
in
{
  flake.nixosConfigurations.leod = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit self agenix; };
    modules = [
      self.nixosModules.leod-configuration
      self.nixosModules.impermanence
      self.nixosModules.tank-mount
      self.nixosModules.nix-index
      self.nixosModules.ankama-launcher
      self.nixosModules.backlight-metrics
      agenix.nixosModules.default
      self.nixosModules.nixos-workstation
      self.nixosModules.workstation
      self.nixosModules.nixos-base
      self.nixosModules.base
      self.nixosModules.unfree
    ];
  };
}
