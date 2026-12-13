# Downloads every source that a host or home would have to fetch itself
# because the binary cache doesn't hold its build: unfree packages, and
# anything this repo builds. Upstream servers delete old files (TeamSpeak
# removes each build once the next ships), and evaluation alone never
# notices, so a dead URL otherwise only shows when an Upgrade fails.
# Exits non-zero, listing the failed downloads, when any source can't be
# fetched. Run it with an empty store, as CI does: locally built outputs
# are skipped.
root="$(git rev-parse --show-toplevel)"
cd "$root"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

targets=()
while IFS= read -r host; do
  targets+=(".#nixosConfigurations.\"$host\".config.system.build.toplevel")
done < <(nix eval --json .#nixosConfigurations --apply builtins.attrNames | jq -r '.[]')
while IFS= read -r home; do
  targets+=(".#homeConfigurations.\"$home\".activationPackage")
done < <(nix eval --json .#homeConfigurations --apply builtins.attrNames | jq -r '.[]')

# The dry run lists, after "will be built:", every derivation the cache
# can't substitute, one indented store path per line.
nix build --dry-run "${targets[@]}" 2>"$tmp/dry-run"
grep -E '^  /nix/store/[^ ]+\.drv$' "$tmp/dry-run" | sed 's/^  //' >"$tmp/to-build" || true

if [ ! -s "$tmp/to-build" ]; then
  echo "every build is in the binary cache: nothing to download"
  exit 0
fi

xargs nix derivation show <"$tmp/to-build" >"$tmp/derivations.json"
jq -r -f "$FIXED_OUTPUTS_JQ" "$tmp/derivations.json" | sort >"$tmp/sources"
echo "downloading $(wc -l <"$tmp/sources") uncached sources"

failed=()
while IFS= read -r drv; do
  if ! nix build --no-link "$drv^*" 2>"$tmp/err"; then
    failed+=("$drv")
    tail -n 5 "$tmp/err" >&2
  fi
done <"$tmp/sources"

if [ "${#failed[@]}" -gt 0 ]; then
  echo "these sources can't be downloaded:" >&2
  printf '  %s\n' "${failed[@]}" >&2
  exit 1
fi
echo "every uncached source downloads"
