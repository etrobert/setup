# Points etrobert/nixpkgs's patched branch at the given nixpkgs commit with
# patches/NixOS/nixpkgs/*.patch applied. Run from the flake root.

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
done
git add --all

previous=$(git ls-remote "$fork" "refs/heads/$branch" | cut --fields=1)
git fetch --quiet --depth 1 "$fork" "$previous"

# GitHub rejects pushes that change workflow files from a token without the workflow scope.
git rm -r --quiet --cached .github
git read-tree --prefix=.github/ "$previous:.github"

tree=$(git write-tree)
if git diff --quiet "$previous" "$tree"; then
  echo "$branch already has nixpkgs $rev with these patches"
  exit 0
fi

# The previous head as parent keeps the commits older locks name reachable, without a force push.
# nixpkgs' commit is not a parent: pushing it would push its workflow files too.
head=$(git commit-tree -p "$previous" -m "nixpkgs $rev with patches" "$tree")

git push --quiet "$fork" "$head:refs/heads/$branch"
echo "$branch is now $head"
