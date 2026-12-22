# Which aspect functions take den's `home` without a default, and the
# `home-defaults` check that fails on one.
#
# A home built inside a host never binds `home`, so den drops a module or
# aspect-level function that takes it with no default, without an error. The
# defaulting form (`home ? null, user ? home.user, ...`) lands in every home
# (docs/den-gotchas.md).
{ aspectFiles, lib, ... }:
let
  # The 1-based numbers of the lines in `text` that open an argument set taking
  # `home` with no default.
  bareHomeLinesIn =
    text:
    let
      # Each line up to its comment. A `#` in a string cuts it too, which only
      # hides text that can't hold an argument set.
      lines = map (line: lib.head (lib.splitString "#" line)) (lib.splitString "\n" text);
      count = lib.length lines;
      lineAt = n: lib.elemAt lines (n - 1);
      # The end of an argument set: `}:`, or `}@args:` when it is bound.
      argsEnd = "} *(@ *[A-Za-z_][A-Za-z0-9_'-]* *)?:";
      # `{ config, home, ... }:`
      singleLine = line: builtins.match ".*\\{([^{}]*,)? *home *(,[^{}]*)?${argsEnd}.*" line != null;
      # Whether the first line from `n` on that holds a closing brace ends an
      # argument set. A brace in an argument's default (`extra ? { }`) ends the
      # search early, which nixfmt's layout makes rare enough to accept.
      nextBraceEndsArgs =
        n:
        n <= count
        && (
          if lib.hasInfix "}" (lineAt n) then
            builtins.match " *${argsEnd}.*" (lineAt n) != null
          else
            nextBraceEndsArgs (n + 1)
        );
      # `home,` alone on a line, as nixfmt lays out a set too long for one.
      multiLine = n: builtins.match " *home *,? *" (lineAt n) != null && nextBraceEndsArgs (n + 1);
    in
    lib.filter (n: singleLine (lineAt n) || multiLine n) (lib.range 1 count);

  # The argument sets in `files` (an attrset of path under modules/aspects to
  # text) that take `home` with no default, as `{ file; line; }`.
  bareHomeArgs =
    files:
    lib.concatLists (
      lib.mapAttrsToList (file: text: map (line: { inherit file line; }) (bareHomeLinesIn text)) files
    );

  bare = bareHomeArgs aspectFiles;
in
{
  _module.args.bareHomeArgs = bareHomeArgs;

  perSystem =
    { pkgs, ... }:
    {
      checks.home-defaults =
        if bare == [ ] then
          pkgs.writeText "home-defaults" "ok"
        else
          throw ''
            These aspect files take den's `home` without a default:
            ${lib.concatMapStrings (b: "  modules/aspects/${b.file}:${toString b.line}\n") bare}
            A home built inside a host binds no `home` and drops them silently. Take
            `home ? null` and default `user ? home.user` or `host ? home.host` instead
            (docs/den-gotchas.md, "A home built inside a host binds no `home`").'';
    };
}
