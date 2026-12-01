# Compares every host's NixOS build and every home-manager build in the
# working tree against a git ref (default: HEAD). Prints "identical" per build,
# or a trimmed nix-diff of what changed. Exits 1 if anything differs.
ref="${1:-HEAD}"
root="$(git rev-parse --show-toplevel)"
cd "$root"

tmp="$(mktemp -d)"
# shellcheck disable=SC2329 # invoked by the EXIT trap
cleanup() {
  git worktree remove --force "$tmp/ref" >/dev/null 2>&1 || true
  rm -rf "$tmp"
}
trap cleanup EXIT

git worktree add --detach --quiet "$tmp/ref" "$ref"

untracked="$(git ls-files --others --exclude-standard -- modules)"
if [ -n "$untracked" ]; then
  echo "note: untracked files are invisible to the flake (git add -N them to include):"
  while read -r file; do echo "  $file"; done <<<"$untracked"
fi
if ! git diff --quiet "$ref" -- flake.lock; then
  echo "note: flake.lock differs from $ref, so builds may differ for that reason alone"
fi

# Prints a derivation path, or the tail of the evaluation error.
drv_path() {
  if ! nix eval --raw "$1#$2" 2>"$tmp/err"; then
    echo "evaluation failed for $1#$2:" >&2
    grep -v '^warning:\|^trace:' "$tmp/err" | tail -n 15 >&2
    return 1
  fi
}

targets() {
  nix eval --json "$1#nixosConfigurations" --apply builtins.attrNames 2>/dev/null |
    jq -r '.[] | "nixosConfigurations.\"\(.)\".config.system.build.toplevel.drvPath"'
  nix eval --json "$1#homeConfigurations" --apply builtins.attrNames 2>/dev/null |
    jq -r '.[] | "homeConfigurations.\"\(.)\".activationPackage.drvPath"'
}

status=0
while read -r target; do
  label="$(echo "$target" | sed -E 's/^([a-zA-Z]+)\."([^"]+)".*/\1 \2/')"
  if ! before="$(drv_path "$tmp/ref" "$target")"; then
    echo "$label: missing or broken at $ref"
    status=1
    continue
  fi
  if ! after="$(drv_path "$root" "$target")"; then
    echo "$label: broken in the working tree"
    status=1
    continue
  fi
  if [ "$before" = "$after" ]; then
    echo "$label: identical"
  else
    echo "$label: DIFFERS"
    # head closes the pipe early; under pipefail the SIGPIPE would end the loop.
    nix-diff --color never --skip-already-compared "$before" "$after" | cut -c1-160 | head -n 40 || true
    status=1
  fi
done < <(targets "$root" | sort -u)

exit "$status"
