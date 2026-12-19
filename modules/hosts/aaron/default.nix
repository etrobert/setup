{
  self,
  inputs,
  ...
}:
let
  inherit (inputs)
    nix-darwin
    home-manager
    agenix
    nix-homebrew
    ;
in
{
  flake.darwinConfigurations.aaron = nix-darwin.lib.darwinSystem {
    specialArgs = {
      inherit
        self
        agenix
        nix-darwin
        ;
    };
    modules = [
      self.darwinModules.aaron-configuration
      home-manager.darwinModules.home-manager
      agenix.darwinModules.default
      self.darwinModules.agenix
      nix-homebrew.darwinModules.nix-homebrew
      {
        nix-homebrew = {
          enable = true;
          enableRosetta = true;
          user = "soft";
        };
      }
      self.darwinModules.workstation
      self.darwinModules.base
      self.darwinModules.git
      self.darwinModules.mosh
      self.darwinModules.ssh
      self.darwinModules.tailscale
      self.darwinModules.tmux
      self.darwinModules.unfree
      self.darwinModules.nix-index
      self.darwinModules.ntfy-desktop
      self.darwinModules.github-runner
      self.darwinModules.atuin-login
      self.darwinModules.neovim
      self.darwinModules.signal
    ];
  };
}
