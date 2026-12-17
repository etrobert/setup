_: {
  perSystem =
    { pkgs, ... }:
    {
      packages.nixpkgs-fork = pkgs.writeShellApplication {
        name = "nixpkgs-fork";
        runtimeInputs = with pkgs; [
          coreutils
          gh
          gitMinimal
          gnupatch
          patchutils
        ];
        inheritPath = false;
        text = builtins.readFile ./nixpkgs-fork.sh;
      };
    };
}
