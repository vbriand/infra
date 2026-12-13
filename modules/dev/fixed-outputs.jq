# Reads `nix derivation show` JSON and prints the path of every
# fixed-output derivation in it: the downloads, whose outputs declare a hash.
.derivations
| to_entries[]
| select(.value.outputs | any(.hash != null))
| "/nix/store/\(.key)"
