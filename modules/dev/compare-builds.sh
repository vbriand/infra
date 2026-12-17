# Compares every host's NixOS build and every home-manager build in the
# working tree against a git ref (default: HEAD), then the `entities` output
# (the facts den resolved for each host and user), which can change without any
# build changing, for example a setting moved to a path no aspect reads. Prints
# "identical" per build and for entities, or what changed: the derivations
# that changed in their own right (the rest differ only through them or
# through package order), the first 40 lines of a trimmed diff, and the
# installed packages added or removed. Each diff is kept whole under
# compare-builds/ in the checkout's git folder, named in the output when cut.
# Repeats every verdict at the end so `| tail` shows them all. Exits 1 if
# anything differs.
#
# A build whose package sets list the same packages in another order (packages
# moved between aspects) has new derivation paths all the way up. When that is
# its only difference (package-order.jq) and each reordered set builds to the
# same files, it is "identical but for package order", which doesn't fail.
# Likewise, entities that differ only in a host's aspectTree (includes moved
# between aspects, as a refactor does) are "identical but for aspectTree".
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

# Prints the flake's `entities` output as sorted JSON.
entities_of() {
  nix eval --json "$1#entities" 2>/dev/null | jq -S .
}

# Drops each host's aspectTree from sorted `entities` JSON on stdin: which
# include brings an aspect, rather than what any entity is.
without_aspect_trees() {
  jq -S 'map_values(del(.aspectTree))'
}

# Maps a build target to the attribute of the package set it installs
# (system-path for a host, home-manager-path for a home).
package_set_of() {
  case "$1" in
    nixosConfigurations.*) echo "${1%.config.system.build.toplevel.drvPath}.config.system.path.drvPath" ;;
    homeConfigurations.*) echo "${1%.activationPackage.drvPath}.config.home.path.drvPath" ;;
  esac
}

# Prints the store paths a package set's derivation installs, sorted, once each.
store_paths_of() {
  nix derivation show "$1" 2>/dev/null |
    jq -r '.derivations[].structuredAttrs.chosenOutputs[].paths[]' | sort -u
}

# Prints store paths' names without their hash, sorted, once each.
names_of() {
  sed -E 's|^/nix/store/[a-z0-9]{32}-||' "$1" | sort -u
}

# Prints the packages a build installs that were added or removed, which
# nix-diff hides in the package set's environment.
package_changes() {
  local attr before_set after_set
  attr="$(package_set_of "$1")"
  before_set="$(nix eval --raw "$tmp/ref#$attr" 2>/dev/null)" || return 0
  after_set="$(nix eval --raw "$root#$attr" 2>/dev/null)" || return 0
  [ "$before_set" != "$after_set" ] || return 0
  store_paths_of "$before_set" >"$tmp/paths-before"
  store_paths_of "$after_set" >"$tmp/paths-after"
  echo "  installed packages:"
  if ! diff --old-line-format='    - %L' --new-line-format='    + %L' --unchanged-line-format='' \
    <(names_of "$tmp/paths-before") <(names_of "$tmp/paths-after"); then
    return 0
  fi
  if cmp -s "$tmp/paths-before" "$tmp/paths-after"; then
    echo "    unchanged (only their order or duplicate entries changed)"
  else
    echo "    same names (a package's build changed)"
  fi
}

# Succeeds when two builds' derivations differ only by the order of packages
# in their package sets (package-order.jq), leaving each reordered set's
# [before, after] derivations in $tmp/package-sets.
reordered_only() {
  nix-store --query --requisites "$1" | grep '\.drv$' | sort >"$tmp/drvs-before"
  nix-store --query --requisites "$2" | grep '\.drv$' | sort >"$tmp/drvs-after"
  comm -23 "$tmp/drvs-before" "$tmp/drvs-after" | xargs -r nix derivation show >"$tmp/show-before.json" 2>/dev/null
  comm -13 "$tmp/drvs-before" "$tmp/drvs-after" | xargs -r nix derivation show >"$tmp/show-after.json" 2>/dev/null
  jq -n --slurpfile before "$tmp/show-before.json" --slurpfile after "$tmp/show-after.json" \
    -f "$PACKAGE_ORDER_JQ" >"$tmp/package-order.json"
  jq -r '.packageSets[] | @tsv' "$tmp/package-order.json" >"$tmp/package-sets"
  jq -e '.other == []' "$tmp/package-order.json" >/dev/null
}

# Prints a built package set's files: each symlink's target, each file's hash.
files_of() {
  cd "$1" && {
    find . -type l -printf '%P -> %l\n'
    find . -type f -exec sha256sum {} + | sed 's|  \./|  |'
  } | sort
}

# Builds each reordered package set on both sides and succeeds when each pair
# holds the same files: with ignoreCollisions, order decides which package's
# file a collision keeps. Leaves what differs in $tmp/files-diff.
same_package_set_files() {
  local set_before set_after out_before out_after
  : >"$tmp/files-diff"
  echo "  (building $(wc -l <"$tmp/package-sets") reordered package sets on each side to compare their files)" >&2
  while IFS=$'\t' read -r set_before set_after; do
    out_before="$(nix-store --realise "$set_before" 2>/dev/null)" || return 2
    out_after="$(nix-store --realise "$set_after" 2>/dev/null)" || return 2
    diff <(files_of "$out_before") <(files_of "$out_after") >>"$tmp/files-diff" || true
  done <"$tmp/package-sets"
  [ ! -s "$tmp/files-diff" ]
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
  ent="$(entities_of "$1" | sha256sum | cut -d ' ' -f 1)" || ent=BROKEN
  printf 'entities\t%s\n' "$ent"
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

# Whole diffs, per checkout (a worktree has its own git folder), from this run only.
diffs="$(git rev-parse --absolute-git-dir)/compare-builds"
rm -rf "$diffs"
mkdir -p "$diffs"

# Keeps stdin in $diffs/<$1>.diff and prints its first $2 lines, then how
# many it left out and where they are.
capped() {
  local file="$diffs/${1// /-}.diff" total
  cat >"$file"
  total="$(wc -l <"$file")"
  head -n "$2" "$file" | cut -c1-160
  if [ "$total" -gt "$2" ]; then
    echo "  … $((total - $2)) more lines, whole diff in $file"
  fi
}

# Prints the derivations package-order.jq found changed in their own right
# (its `other`), at most 20, for a build that differs by more than package order.
own_changes() {
  local total
  jq -r '.other[] | sub("\\.drv$"; "")' "$tmp/package-order.json" >"$tmp/own-changes"
  total="$(wc -l <"$tmp/own-changes")"
  [ "$total" -gt 0 ] || return 0
  echo "  changed in their own right (every other difference follows from these or from package order):"
  head -n 20 "$tmp/own-changes" | sed 's/^/    /'
  if [ "$total" -gt 20 ]; then
    echo "    … and $((total - 20)) more"
  fi
}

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
  elif reordered_only "$before" "$after"; then
    files=0
    same_package_set_files || files=$?
    case "$files" in
      0) verdict "$label: identical but for package order (same files, so unchanged)" ;;
      1)
        verdict "$label: DIFFERS: package order changed a package set's files"
        capped "$label files" 20 <"$tmp/files-diff"
        status=1
        ;;
      *)
        verdict "$label: DIFFERS only by package order (a package set failed to build, so files weren't compared)"
        status=1
        ;;
    esac
  else
    verdict "$label: DIFFERS"
    own_changes
    # Environment bodies (whole build scripts, up to their closing '') would
    # fill the 40 lines: keep only which derivations and inputs changed.
    nix-diff --color never --skip-already-compared "$before" "$after" |
      awk '
        skip { if ($0 ~ /^ *'"''"'$/) skip = 0; next }
        { print }
        /The environments do not match:/ { skip = 1; print "        (environment differs)" }
      ' | capped "$label" 40 || true
    package_changes "$target"
    status=1
  fi
done < <(targets "$root" | sort -u)

if ! entities_of "$tmp/ref" >"$tmp/entities-before"; then
  verdict "entities: missing or broken at $ref"
  status=1
elif ! entities_of "$root" >"$tmp/entities-after"; then
  verdict "entities: broken in the working tree"
  status=1
elif cmp -s "$tmp/entities-before" "$tmp/entities-after"; then
  verdict "entities: identical"
elif cmp -s <(without_aspect_trees <"$tmp/entities-before") <(without_aspect_trees <"$tmp/entities-after"); then
  verdict "entities: identical but for aspectTree (includes moved, same facts)"
  diff -u "$tmp/entities-before" "$tmp/entities-after" | tail -n +3 | capped entities 40 || true
else
  verdict "entities: DIFFERS"
  diff -u "$tmp/entities-before" "$tmp/entities-after" | tail -n +3 | capped entities 40 || true
  status=1
fi

echo
echo "summary against $ref:"
sed 's/^/  /' "$tmp/summary"
exit "$status"
