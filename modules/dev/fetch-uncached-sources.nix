# `fetch-uncached-sources`, which the `sources` workflow runs, and the tests
# of its fixed-output filter: each folder in fixed-outputs-tests/ holds a
# derivations.json (`nix derivation show` output) and the expected.txt of
# fixed-output derivations it should print.
{
  perSystem =
    {
      pkgs,
      lib,
      ...
    }:
    {
      packages.fetch-uncached-sources = pkgs.writeShellApplication {
        name = "fetch-uncached-sources";
        runtimeInputs = with pkgs; [
          coreutils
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
        let
          cases = lib.attrNames (
            lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./fixed-outputs-tests)
          );
        in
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
            '') cases}
            touch $out
          '';
    };
}
