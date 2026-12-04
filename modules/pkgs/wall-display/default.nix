{
  perSystem =
    { pkgs, ... }:
    {
      packages.wall-display = pkgs.buildNpmPackage {
        name = "wall-display";
        src = ./.;
        npmDeps = pkgs.importNpmLock { npmRoot = ./.; };
        npmConfigHook = pkgs.importNpmLock.npmConfigHook;
        # TypeScript 7 on npm fetches a native binary for every platform
        nativeBuildInputs = [ pkgs.typescript ];
        meta.mainProgram = "wall-display";
      };
    };
}
