# Prints, as a Markdown table, the direct inputs whose locked version differs
# between two flake.lock files: the body of a Lock update PR.
# Usage: lock-changes <old flake.lock> <new flake.lock>
jq --raw-output --null-input --slurpfile old "$1" --slurpfile new "$2" '
  # An input refers to its node by name, or by the path from the root of the
  # input it follows.
  def node($lock; $ref):
    if $ref | type == "array"
    then reduce $ref[] as $input ($lock.root; node($lock; $lock.nodes[.].inputs[$input]))
    else $ref
    end;
  # null when the lock has no such input.
  def locked($lock; $input):
    $lock.nodes[$lock.root].inputs[$input] as $ref
    | if $ref == null then null else $lock.nodes[node($lock; $ref)].locked end;
  def version($absent):
    if . == null then $absent
    elif .rev == null then .lastModified | strftime("%Y-%m-%d")
    else "`\(.rev[:7])` \(.lastModified | strftime("%Y-%m-%d"))"
    end;
  # owner/repo for inputs fetched from GitHub, as a github input or over git.
  def github_repo:
    if .type == "github" then "\(.owner)/\(.repo)"
    elif .type == "git" then first(.url | capture("github\\.com[/:](?<repo>[^/]+/[^/]+?)(\\.git)?$").repo) // null
    else null
    end;
  def link($name; $from; $to):
    ($to | github_repo) as $repo
    | if $from != null and $repo != null
      then "[\($name)](https://github.com/\($repo)/compare/\($from.rev)...\($to.rev))"
      else $name
      end;

  $old[0] as $old | $new[0] as $new
  | "| Input | From | To |",
    "| --- | --- | --- |",
    ($old.nodes[$old.root].inputs + $new.nodes[$new.root].inputs | keys[] as $name
      | locked($old; $name) as $from | locked($new; $name) as $to
      | select($from != $to)
      | "| \(link($name; $from; $to)) | \($from | version("added")) | \($to | version("removed")) |")
'
