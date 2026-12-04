{
  perSystem =
    { pkgs, ... }:
    {
      packages.wall-display = pkgs.buildNpmPackage {
        name = "wall-display";
        src = ./.;
        npmDeps = pkgs.importNpmLock { npmRoot = ./.; };
        npmConfigHook = pkgs.importNpmLock.npmConfigHook;
        # npm's TypeScript 7 and esbuild fetch a native binary for every platform
        nativeBuildInputs = [
          pkgs.typescript
          pkgs.esbuild
        ];
        meta.mainProgram = "wall-display";
      };
    };
}
