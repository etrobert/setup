# Adds patches to a package, and fails its build once upstream carries them.
#
#   patchUntilUpstream pkgs.foo [ ./fix.patch ]
#
# A patch that has landed upstream applies in reverse to the new source, so
# before the usual patch phase each one is dry-run reversed: a clean reversal
# means it is upstream now, and the build stops naming the patch to drop. The
# check runs only when the package rebuilds, which is when nixpkgs bumps it.
#
# --fuzz=0: with patch's default fuzz, a small hunk can reverse against source
# that never had the change. A fix that lands in another form doesn't reverse;
# the patch then fails to apply, which still stops the build.
#
# A patch fetched from a forge should be a commit's `.patch`, not a PR's: the PR
# one changes on every push, and its hash with it.
_: {
  perSystem =
    { lib, ... }:
    {
      legacyPackages.patchUntilUpstream =
        package: patches:
        package.overrideAttrs (old: {
          patches = old.patches or [ ] ++ patches;
          prePatch = ''
            for upstreamed in ${lib.escapeShellArgs patches}; do
              if patch ''${patchFlags:--p1} --reverse --dry-run --force --fuzz=0 --silent \
                < "$upstreamed" > /dev/null 2>&1; then
                echo "''${upstreamed#*-} is upstream now: drop it"
                exit 1
              fi
            done
          ''
          + old.prePatch or "";
        });
    };
}
