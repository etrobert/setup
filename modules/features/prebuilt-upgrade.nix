_: {
  flake.nixosModules.prebuilt-upgrade =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      prebuilt = "/var/lib/nixos-upgrade/prebuilt";

      fetchPrebuilt = pkgs.writeShellApplication {
        name = "fetch-prebuilt";

        runtimeInputs = [
          config.nix.package
          pkgs.coreutils
          pkgs.curl
          pkgs.gitMinimal
        ];

        inheritPath = false;

        text = ''
          rev=$(git ls-remote --exit-code https://github.com/etrobert/setup.git refs/heads/deploy-prebuilt | cut --fields=1)
          # By revision: GitHub caches branch URLs for 5 minutes.
          system=$(curl --fail --silent --show-error "https://raw.githubusercontent.com/etrobert/setup/$rev/${config.networking.hostName}")
          nix build "$system" --max-jobs 0 --out-link ${prebuilt} --print-build-logs
        '';
      };
    in
    {
      system.autoUpgrade = {
        flake = lib.mkForce null;
        # nixpkgs adds --no-build-output, meant for channels.
        flags = lib.mkForce [ "--store-path ${prebuilt}" ];
      };

      systemd.services.nixos-upgrade.serviceConfig.ExecStartPre = [ (lib.getExe fetchPrebuilt) ];
    };
}
