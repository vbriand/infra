# Which aspect settings each aspect file reads, and the `settings-reads` check
# that fails on a read of another aspect's settings.
#
# An aspect reads only its own settings, or those of an aspect it lists in
# `includes` (CODING_STANDARDS.md). A file may read the settings of every
# aspect it defines: the aspect its path names and the aspects nested in it.
{
  den,
  inputs,
  lib,
  ...
}:
let
  # The dotted settings paths `text` reads through `user.settings.` or
  # `host.settings.`, e.g. `applications.gaming.steam` from
  # `inherit (home.user.settings.applications.gaming.steam) userIdSecret;`.
  settingsReadsIn =
    text:
    map (match: lib.elemAt match 1) (
      lib.filter builtins.isList (
        builtins.split "(user|host)\\.settings\\.([A-Za-z0-9_-]+(\\.[A-Za-z0-9_-]+)*)" text
      )
    );

  # The aspect path an aspect file defines, from its path under
  # modules/aspects: `applications/gaming/steam.nix` and
  # `applications/development/vcs/git/git.nix` give `applications.gaming.steam`
  # and `applications.development.vcs.git`.
  aspectPathOf =
    file:
    let
      parts = lib.splitString "/" (lib.removeSuffix ".nix" file);
      n = lib.length parts;
    in
    lib.concatStringsSep "." (
      if n > 1 && lib.elemAt parts (n - 1) == lib.elemAt parts (n - 2) then lib.init parts else parts
    );

  # The dotted paths of the aspects the aspect at `path` lists in `includes`.
  # `aspects` is the `den.aspects` tree. An include is an aspect when it
  # carries a `meta.aspect-chain` list and a name, so policies and guards
  # (whose chain is null) are skipped. Its bare name is `name`, or `meta.name`
  # where den sets no `name`: `meta.name` alone may be a location such as
  # "den.aspects.hogwarts.includes.[definition 1-entry 9]".
  includedAspectPaths =
    aspects: path:
    let
      node = lib.attrByPath (lib.splitString "." path) { } aspects;
      nameOf = i: i.name or i.meta.name or null;
      includes = lib.filter (
        i:
        builtins.isAttrs i && builtins.isList (i.meta.aspect-chain or null) && builtins.isString (nameOf i)
      ) (if builtins.isList (node.includes or null) then node.includes else [ ]);
    in
    map (i: lib.concatStringsSep "." (i.meta.aspect-chain ++ [ (nameOf i) ])) includes;

  # The reads in `files` (an attrset of path under modules/aspects to text)
  # of settings that are neither the file's own aspect's (or nested in it) nor
  # those of an aspect it includes, as `{ file; read; }`. `aspects` is the
  # `den.aspects` tree.
  foreignSettingsReads =
    aspects: files:
    lib.concatLists (
      lib.mapAttrsToList (
        file: text:
        let
          own = aspectPathOf file;
          allowed = [ own ] ++ includedAspectPaths aspects own;
          isAllowed = read: lib.any (path: read == path || lib.hasPrefix "${path}." read) allowed;
        in
        map (read: { inherit file read; }) (lib.filter (read: !isAllowed read) (settingsReadsIn text))
      ) files
    );

  # Every aspect file's text, keyed by its path under modules/aspects. Tests and
  # files import-tree skips (a leading underscore) define no aspect.
  aspectFiles =
    let
      root = "${inputs.self}/modules/aspects";
      walk =
        dir:
        lib.concatLists (
          lib.mapAttrsToList (
            name: type:
            let
              rel = if dir == "" then name else "${dir}/${name}";
            in
            if lib.hasPrefix "_" name then
              [ ]
            else if type == "directory" then
              walk rel
            else
              lib.optional (lib.hasSuffix ".nix" name && !lib.hasSuffix "-tests.nix" name) rel
          ) (builtins.readDir "${root}/${dir}")
        );
    in
    lib.genAttrs (walk "") (file: builtins.readFile "${root}/${file}");

  foreign = foreignSettingsReads den.aspects aspectFiles;
in
{
  _module.args = {
    inherit
      settingsReadsIn
      aspectPathOf
      aspectFiles
      includedAspectPaths
      foreignSettingsReads
      ;
  };

  perSystem =
    { pkgs, ... }:
    {
      checks.settings-reads =
        if foreign == [ ] then
          pkgs.writeText "settings-reads" "ok"
        else
          throw ''
            These aspect files read settings of an aspect they neither define nor include:
            ${lib.concatMapStrings (r: "  modules/aspects/${r.file}: ${r.read}\n") foreign}
            Move the setting to the aspect that reads it, or list its aspect in `includes`
            and say so in a comment at the read (CODING_STANDARDS.md).'';
    };
}
