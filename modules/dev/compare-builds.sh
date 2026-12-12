# Compares every host's NixOS build and every home-manager build in the
# working tree against a git ref (default: HEAD). Prints "identical" per build,
# or a trimmed nix-diff of what changed, then repeats every build's verdict at
# the end so `| tail` shows them all. Exits 1 if anything differs.
#
# With `--each <base>`, compares every commit in <base>..HEAD against its
# parent instead, one line per commit, evaluating each commit once. Use it
# after rewriting a branch's history to re-check each commit on its own; run
# the plain form on a commit to see what one DIFFERS line changed.
root="$(git rev-parse --show-toplevel)"
cd "$root"

tmp="$(mktemp -d)"
# shellcheck disable=SC2329 # invoked by the EXIT trap
cleanup() {
  git worktree remove --force "$tmp/ref" >/dev/null 2>&1 || true
  git worktree remove --force "$tmp/each" >/dev/null 2>&1 || true
  rm -rf "$tmp"
}
trap cleanup EXIT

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

label_of() {
  echo "$1" | sed -E 's/^([a-zA-Z]+)\."([^"]+)".*/\1 \2/'
}

# Prints "<label>\t<drv path or BROKEN>" for every build of the flake in $1.
snapshot() {
  while read -r target; do
    drv="$(nix eval --raw "$1#$target" 2>/dev/null)" || drv=BROKEN
    printf '%s\t%s\n' "$(label_of "$target")" "$drv"
  done < <(targets "$1" | sort -u) | sort
}

if [ "${1:-}" = "--each" ]; then
  base="${2:?usage: compare-builds --each <base>}"
  # join needs both sides sorted the same way.
  export LC_ALL=C
  git worktree add --detach --quiet "$tmp/each" "$base"
  snapshot "$tmp/each" >"$tmp/prev"
  status=0
  while read -r commit; do
    git -C "$tmp/each" checkout --quiet --detach "$commit"
    snapshot "$tmp/each" >"$tmp/cur"
    changed="$(join -t $'\t' -a 1 -a 2 -e MISSING -o 0,1.2,2.2 "$tmp/prev" "$tmp/cur" |
      awk -F '\t' '$2 != $3 { print $1 ($3 == "BROKEN" ? " (broken)" : "") }' | paste -sd ',' - | sed 's/,/, /g')"
    note=""
    if ! git diff --quiet "$commit^" "$commit" -- flake.lock; then
      note=" (flake.lock changed)"
    fi
    if [ -z "$changed" ]; then
      result="identical"
    else
      result="DIFFERS: $changed"
      status=1
    fi
    echo "$(git log -1 --format='%h %s' "$commit"): $result$note"
    mv "$tmp/cur" "$tmp/prev"
  done < <(git rev-list --reverse "$base..HEAD")
  exit "$status"
fi

ref="${1:-HEAD}"
git worktree add --detach --quiet "$tmp/ref" "$ref"

untracked="$(git ls-files --others --exclude-standard -- modules)"
if [ -n "$untracked" ]; then
  echo "note: untracked files are invisible to the flake (git add -N them to include):"
  while read -r file; do echo "  $file"; done <<<"$untracked"
fi
if ! git diff --quiet "$ref" -- flake.lock; then
  echo "note: flake.lock differs from $ref, so builds may differ for that reason alone"
fi

# Prints a build's verdict and keeps it for the summary.
verdict() {
  echo "$1"
  echo "$1" >>"$tmp/summary"
}

status=0
while read -r target; do
  label="$(label_of "$target")"
  if ! before="$(drv_path "$tmp/ref" "$target")"; then
    verdict "$label: missing or broken at $ref"
    status=1
    continue
  fi
  if ! after="$(drv_path "$root" "$target")"; then
    verdict "$label: broken in the working tree"
    status=1
    continue
  fi
  if [ "$before" = "$after" ]; then
    verdict "$label: identical"
  else
    verdict "$label: DIFFERS"
    # head closes the pipe early; under pipefail the SIGPIPE would end the loop.
    nix-diff --color never --skip-already-compared "$before" "$after" | cut -c1-160 | head -n 40 || true
    status=1
  fi
done < <(targets "$root" | sort -u)

echo
echo "summary against $ref:"
sed 's/^/  /' "$tmp/summary"
exit "$status"
