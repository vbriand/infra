# Reads $before and $after, each the `nix derivation show` output (one or
# more documents) of the derivations only one of two builds has, and explains
# their differences by package order:
#
#   other:      names of derivations that differ for another reason, or that
#               have no counterpart. Empty when package order is the only
#               change.
#   packageSets: [before, after] derivation paths of the package sets
#               (buildEnvs: system-path, man-paths, …) that differ, whose
#               files the caller compares, since a reordered set can resolve
#               a file collision differently.
#
# A derivation is matched to the one of the same name on the other side; it
# then differs only by package order if its JSON is equal once every matched
# derivation's hashes (its own and its outputs') are rewritten to their after
# values, and package sets' packages are sorted. Derivations sharing a name
# (a system and a user unit) are matched by that same equality, round by
# round, since each match lets more hashes be rewritten.

def entries: map(.derivations | to_entries[]) | map(.name = .key[33:]);

def isPackageSet: .structuredAttrs.chosenOutputs != null;

# A package set's packages in a fixed order, so reordering them changes nothing.
def normal:
  if isPackageSet then .structuredAttrs.chosenOutputs |= sort_by(tojson) else . end;

def rewrite($hashes):
  tojson | gsub("(?<h>[0-9a-z]{32})-"; "\($hashes[.h] // .h)-") | fromjson;

# The hashes a match rewrites: the derivation's own and its outputs'.
def hashPairs:
  .[1] as $after
  | [.[0].key[0:32], $after.key[0:32]],
    (
      .[0].value.outputs
      | to_entries[]
      | [(.value.path // "")[0:32], ($after.value.outputs[.key].path // "")[0:32]]
      | select(.[0] != "" and .[1] != "")
    );

def hashMap: map({ key: .[0], value: .[1] }) | from_entries;

# [before, after] entries are equal once hashes, theirs included, are rewritten.
def same($hashes):
  ($hashes + ([hashPairs] | hashMap)) as $all
  | (.[0].value | rewrite($all) | normal) == (.[1].value | normal);

# Matches what it can in {pairs, b, a, hashes}, round by round.
def pairUp:
  . as $s
  | [
      $s.b[] as $x
      | ($s.a | map(select(.name == $x.name))) as $candidates
      | if ($s.b | map(select(.name == $x.name)) | length) == 1 and ($candidates | length) == 1 then
          [$x, $candidates[0]]
        else
          [$candidates[] | select([$x, .] | same($s.hashes))]
          | if length == 1 then [$x, .[0]] else empty end
        end
    ]
  # An after derivation two before ones both match is left unmatched.
  | group_by(.[1].key)
  | map(select(length == 1)[0]) as $new
  | if $new == [] then
      $s
    else
      {
        pairs: ($s.pairs + $new),
        b: [$s.b[] | select(.key as $k | $new | all(.[0].key != $k))],
        a: [$s.a[] | select(.key as $k | $new | all(.[1].key != $k))],
        hashes: ($s.hashes + ([$new[] | hashPairs] | hashMap))
      }
      | pairUp
    end;

{ pairs: [], b: ($before | entries), a: ($after | entries), hashes: { } }
| pairUp
| .hashes as $hashes
| {
    other: (
      [.b[].name, .a[].name] + [.pairs[] | select(same($hashes) | not) | .[0].name]
      | unique
    ),
    packageSets: [
      .pairs[]
      | select(.[0].value | isPackageSet)
      | map("/nix/store/\(.key)")
    ] | sort
  }
