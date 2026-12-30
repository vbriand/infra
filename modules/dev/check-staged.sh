# Runs `nix flake check` on exactly what is staged, ignoring unstaged changes
# and untracked files, by checking out the index in a temporary worktree.
root="$(git rev-parse --show-toplevel)"
cd "$root"

tmp="$(mktemp -d)"
# shellcheck disable=SC2329 # invoked by the EXIT trap
cleanup() {
  git worktree remove --force "$tmp/staged" >/dev/null 2>&1 || true
  rm -rf "$tmp"
}
trap cleanup EXIT

# A throwaway, unsigned commit of the index; it is never referenced by a branch.
staged="$(git -c commit.gpgSign=false commit-tree "$(git write-tree)" -p HEAD -m "staged changes")"
# Git sets GIT_INDEX_FILE for hooks (e.g. `git commit -a`); the worktree and nix need their own.
unset GIT_INDEX_FILE
git worktree add --detach --quiet "$tmp/staged" "$staged"

# abort-on-warn turns evaluation warnings (renamed or deprecated options) into errors.
# A pass lists every check, over 100 lines, so only a failure prints its log.
if ! nix flake check --option abort-on-warn true "$tmp/staged" >"$tmp/log" 2>&1; then
  cat "$tmp/log" >&2
  exit 1
fi
echo "all checks passed"
