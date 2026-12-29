# Downloads every source that a host or home would have to fetch itself
# because the binary cache doesn't hold its build: unfree packages, and
# anything this repo builds. Upstream servers delete old files (TeamSpeak
# removes each build once the next ships), and evaluation alone never
# notices, so a dead URL otherwise only shows when an Upgrade fails.
# Exits non-zero, listing the failed downloads, when any source can't be
# fetched. A source whose servers only answered HTTP 429 (too many requests)
# doesn't count as failed: it is listed apart, as rate limited and not
# checked, with a GitHub warning annotation, and leaves the exit code at zero.
# Run it with an empty store, as CI does: locally built outputs are skipped.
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
rate_limited=()
while IFS= read -r drv; do
  if ! nix build --no-link "$drv^*" 2>"$tmp/err"; then
    tail -n 5 "$tmp/err" >&2
    # Without a log, as when a dependency failed, the download counts as failed.
    nix log "$drv" >"$tmp/log" 2>/dev/null || true
    if [ "$(download-failure "$tmp/log" "$tmp/err")" = rate-limited ]; then
      rate_limited+=("$drv")
    else
      failed+=("$drv")
    fi
  fi
done <"$tmp/sources"

if [ "${#rate_limited[@]}" -gt 0 ]; then
  echo "these sources are rate limited (HTTP 429) and were not checked:" >&2
  printf '  %s\n' "${rate_limited[@]}" >&2
  printf '::warning::rate limited (HTTP 429), not checked: %s\n' "${rate_limited[@]}"
fi
if [ "${#failed[@]}" -gt 0 ]; then
  echo "these sources can't be downloaded:" >&2
  printf '  %s\n' "${failed[@]}" >&2
  exit 1
fi
if [ "${#rate_limited[@]}" -gt 0 ]; then
  echo "every other uncached source downloads"
else
  echo "every uncached source downloads"
fi
