# `lock-changes`, which writes the Lock update PR's body, and its tests: each
# folder in lock-changes-tests/ holds an old.lock, a new.lock and the
# expected.md the pair should print.
{
  perSystem =
    {
      pkgs,
      lib,
      self',
      ...
    }:
    {
      packages.lock-changes = pkgs.writeShellApplication {
        name = "lock-changes";
        runtimeInputs = [ pkgs.jq ];
        text = builtins.readFile ./lock-changes.sh;
      };

      checks.lock-changes =
        let
          cases = lib.attrNames (
            lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./lock-changes-tests)
          );
        in
        pkgs.runCommand "lock-changes-tests" { nativeBuildInputs = [ pkgs.diffutils ]; } ''
          ${lib.concatMapStrings (case: ''
            echo "lock-changes: ${case}"
            ${lib.getExe self'.packages.lock-changes} \
              ${./lock-changes-tests}/${case}/old.lock ${./lock-changes-tests}/${case}/new.lock > actual.md
            diff -u ${./lock-changes-tests}/${case}/expected.md actual.md
          '') cases}
          touch $out
        '';
    };
}
