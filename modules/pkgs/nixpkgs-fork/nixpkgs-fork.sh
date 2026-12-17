# Points etrobert/nixpkgs's patched branch at the given nixpkgs commit with
# patches/NixOS/nixpkgs/*.patch applied as commits. Run from the flake root.

fork=https://github.com/etrobert/nixpkgs.git
branch=patched

rev=${1:?usage: nixpkgs-fork <nixpkgs commit>}
shopt -s nullglob
patches=("$PWD"/patches/NixOS/nixpkgs/*.patch)

work=$(mktemp --directory)
trap 'rm --recursive --force "$work"' EXIT
cd "$work"

git init --quiet
git config user.name "nixpkgs-fork"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git config credential.helper '!gh auth git-credential'

git fetch --quiet --depth 1 https://github.com/NixOS/nixpkgs.git "$rev"
git checkout --quiet --detach FETCH_HEAD
# patch, not git am: git am rejects context that moved since the pull request's base.
# --fuzz=0: stdenv's default fuzz of 2 can land a hunk where its context no longer matches.
# Release notes only feed the manual, and their context rarely matches nixos-unstable.
for file in "${patches[@]}"; do
  filterdiff --exclude='*/nixos/doc/manual/release-notes/*' "$file" |
    patch --strip=1 --fuzz=0 --no-backup-if-mismatch
  git add --all
  git commit --quiet --message "$(basename "$file")"
done

previous=$(git ls-remote "$fork" "refs/heads/$branch" | cut --fields=1)
if [ -n "$previous" ]; then
  git fetch --quiet --depth 1 "$fork" "$previous"
  if git diff --quiet "$previous" HEAD; then
    echo "$branch already has nixpkgs $rev with these patches"
    exit 0
  fi
  # The previous head as a second parent keeps the commits older locks name
  # reachable, without a force push.
  head=$(git commit-tree -p HEAD -p "$previous" -m "nixpkgs $rev with patches" "HEAD^{tree}")
else
  head=$(git rev-parse HEAD)
fi

git push --quiet "$fork" "$head:refs/heads/$branch"
echo "$branch is now $head"
