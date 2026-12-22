# Lock update of nix-secrets only. nix-secrets is fetched over SSH, and the SSH
# key is itself a sops secret: when the home's secrets are broken, so is the
# fetch. Load the key from the pinned secrets into a throwaway agent, never
# onto disk, so the update works either way.
root="$(git rev-parse --show-toplevel)"
cd "$root"

export SOPS_AGE_KEY_FILE="${SOPS_AGE_KEY_FILE:-$HOME/.config/sops/age/keys.txt}"

# Only a host that sets the user's `ssh.keySecret` holds their age key. A host
# that doesn't (beauxbatons) declares no secret of theirs, so it has nothing to
# decrypt the key with: there the fetch uses the user's own SSH agent and keys.
if [ ! -r "$SOPS_AGE_KEY_FILE" ]; then
  echo "lock-secrets: no age key at $SOPS_AGE_KEY_FILE, so your SSH key isn't" >&2
  echo "loaded from sops: fetching nix-secrets with your own SSH setup." >&2
else
  eval "$(ssh-agent -s)" >/dev/null
  # shellcheck disable=SC2329 # invoked by the EXIT trap
  cleanup() { ssh-agent -k >/dev/null; }
  trap cleanup EXIT

  pinned="$(nix flake archive --json | jq -r '.inputs["nix-secrets"].path')"
  # Assumes the user's `ssh.keySecret` setting names `keys/ssh/<user name>`:
  # reading the setting would make this depend on the flake evaluating, one more
  # way to fail when a broken home needs it.
  sops -d --extract "[\"keys\"][\"ssh\"][\"$USER\"]" "$pinned/secrets.yaml" | ssh-add -q -
fi

nix flake update nix-secrets
