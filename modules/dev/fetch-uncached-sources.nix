# `fetch-uncached-sources`, which the `sources` workflow runs, and the tests
# of its two parts that need no network:
# - the fixed-output filter: each folder in fixed-outputs-tests/ holds a
#   derivations.json (`nix derivation show` output) and the expected.txt of
#   fixed-output derivations it should print;
# - the classifier of failed downloads: each folder in download-failure-tests/
#   holds the log.txt (`nix log`) and err.txt (`nix build`'s error output) of
#   one failed build, and the expected.txt verdict. Both were captured from real
#   `fetchurl` builds, all but dns-failure against a local server answering
#   (or stalling) as each case needs.
{
  perSystem =
    {
      pkgs,
      lib,
      ...
    }:
    let
      casesIn =
        dir: lib.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir dir));

      download-failure = pkgs.writeShellApplication {
        name = "download-failure";
        runtimeInputs = [ pkgs.gnugrep ];
        text = builtins.readFile ./download-failure.sh;
      };
    in
    {
      packages.fetch-uncached-sources = pkgs.writeShellApplication {
        name = "fetch-uncached-sources";
        runtimeInputs = with pkgs; [
          coreutils
          download-failure
          findutils
          git
          gnugrep
          gnused
          jq
        ];
        runtimeEnv.FIXED_OUTPUTS_JQ = ./fixed-outputs.jq;
        text = builtins.readFile ./fetch-uncached-sources.sh;
      };

      checks.fixed-outputs =
        pkgs.runCommand "fixed-outputs-tests"
          {
            nativeBuildInputs = [
              pkgs.diffutils
              pkgs.jq
            ];
          }
          ''
            ${lib.concatMapStrings (case: ''
              echo "fixed-outputs: ${case}"
              jq -r -f ${./fixed-outputs.jq} ${./fixed-outputs-tests}/${case}/derivations.json | sort > actual.txt
              diff -u ${./fixed-outputs-tests}/${case}/expected.txt actual.txt
            '') (casesIn ./fixed-outputs-tests)}
            touch $out
          '';

      checks.download-failure =
        pkgs.runCommand "download-failure-tests" { nativeBuildInputs = [ pkgs.diffutils ]; }
          ''
            ${lib.concatMapStrings (case: ''
              echo "download-failure: ${case}"
              ${lib.getExe download-failure} \
                ${./download-failure-tests}/${case}/log.txt ${./download-failure-tests}/${case}/err.txt > actual.txt
              diff -u ${./download-failure-tests}/${case}/expected.txt actual.txt
            '') (casesIn ./download-failure-tests)}
            touch $out
          '';
    };
}
