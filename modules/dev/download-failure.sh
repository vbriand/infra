# Says why a source failed to download: prints "rate-limited" when every
# server answered HTTP 429 (too many requests), which says nothing about
# whether the file still exists, and "failed" for anything else.
# Usage: download-failure <nix log's output> <nix build's error output>
#
# It needs both: the error output keeps only the log's last lines, which can
# drop another mirror's 404, and only the error output shows a hash mismatch.
# Every line must be a known one, so an error nobody foresaw is a failure.
log="$1"
err="$2"

failed() {
  echo failed
  exit 0
}

# The source's own builder failed, not a dependency's, and nothing else did.
[ "$(grep -c '^error: ' "$err")" = 1 ] || failed
grep -qE "^error: Cannot build '" "$err" || failed
grep -qxE ' +Reason: builder failed with exit code 1\.' "$err" || failed

# fetchurl gave up on every mirror, rather than failing on a downloaded file.
grep -qxE 'error: cannot download .+ from any mirror' "$log" || failed
grep -qxF 'curl: (22) The requested URL returned error: 429' "$log" || failed

# What fetchurl prints around its 429s: curl's progress meter and retries.
expected=(
  -e ' *'
  -e 'trying .+'
  -e 'warning: archives from Git(Hub|Lab) revisions should use .+'
  -e ' +% Total +% Received .+'
  -e ' +Dload +Upload .+'
  -e '[ 0-9.:kMGTPdh-]+'
  -e 'curl: \(22\) The requested URL returned error: 429'
  -e 'Warning: Problem : HTTP error\. Retrying in .+'
  -e 'error: cannot download .+ from any mirror'
)
if grep -qvxE "${expected[@]}" "$log"; then failed; fi

echo rate-limited
