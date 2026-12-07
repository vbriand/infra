# Lock update of nix-secrets only. nix-secrets is fetched over SSH, and the SSH
# key is itself a sops secret: when the home's secrets are broken, so is the
# fetch. Load the key from the pinned secrets into a throwaway agent, never
# onto disk, so the update works either way.
root="$(git rev-parse --show-toplevel)"
cd "$root"

eval "$(ssh-agent -s)" >/dev/null
# shellcheck disable=SC2329 # invoked by the EXIT trap
cleanup() { ssh-agent -k >/dev/null; }
trap cleanup EXIT

pinned="$(nix flake archive --json | jq -r '.inputs["nix-secrets"].path')"
export SOPS_AGE_KEY_FILE="${SOPS_AGE_KEY_FILE:-$HOME/.config/sops/age/keys.txt}"
sops -d --extract "[\"keys\"][\"ssh\"][\"$USER\"]" "$pinned/secrets.yaml" | ssh-add -q -

nix flake update nix-secrets
