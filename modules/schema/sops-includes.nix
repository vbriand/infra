# Which aspect files use the `sops` option, and the `sops-includes` check that
# fails on one whose aspect doesn't include `secrets`.
#
# The option exists only where `secrets` imports sops-nix's module, so any
# other home or host fails with "The option `sops' does not exist", even under
# `lib.mkIf false` (CODING_STANDARDS.md).
{
  aspectFiles,
  aspectPathOf,
  den,
  includedAspectPaths,
  lib,
  ...
}:
let
  # Whether `text` sets or reads the `sops` option: `sops.secrets…`,
  # `sops = …` or `config.sops.…`.
  usesSops = text: builtins.match ".*(^|[^A-Za-z0-9_-])sops( *=|\\.).*" text != null;

  isSecrets = path: path == "secrets" || lib.hasPrefix "secrets." path;

  # The files in `files` (an attrset of path under modules/aspects to text)
  # that use the `sops` option while their aspect includes neither `secrets`
  # nor an aspect nested in it. `secrets`' own file, which declares the option
  # and nests `secrets.passwords`, is exempt. `aspects` is the `den.aspects`
  # tree.
  sopsUsesWithoutSecrets =
    aspects: files:
    lib.attrNames (
      lib.filterAttrs (
        file: text:
        let
          own = aspectPathOf file;
        in
        usesSops text && !isSecrets own && !lib.any isSecrets (includedAspectPaths aspects own)
      ) files
    );

  missing = sopsUsesWithoutSecrets den.aspects aspectFiles;
in
{
  _module.args.sopsUsesWithoutSecrets = sopsUsesWithoutSecrets;

  perSystem =
    { pkgs, ... }:
    {
      checks.sops-includes =
        if missing == [ ] then
          pkgs.writeText "sops-includes" "ok"
        else
          throw ''
            These aspect files use the `sops` option but don't include `secrets`:
            ${lib.concatMapStrings (file: "  modules/aspects/${file}\n") missing}
            Add `den.aspects.secrets` to the aspect's `includes` (CODING_STANDARDS.md).'';
    };
}
