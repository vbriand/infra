# Unit tests for `unitTestChecks`, run by `nix flake check`.
{
  perSystem =
    { lib, unitTestChecks, ... }:
    let
      passing.testOne = {
        expr = 1;
        expected = 1;
      };
      failing.testOne = {
        expr = 1;
        expected = 2;
      };
      evaluates = value: (builtins.tryEval (builtins.seq value null)).success;
    in
    {
      checks = unitTestChecks {
        subject = "unit-test-checks";
        kind = "helpers";
        tests = {
          testNamesCheckAfterSubjectAndKind = {
            expr = lib.attrNames (unitTestChecks {
              subject = "nh";
              kind = "settings";
              tests = passing;
            });
            expected = [ "nh-settings" ];
          };
          testRejectsUnknownKind = {
            expr = evaluates (unitTestChecks {
              subject = "nh";
              kind = "tests";
              tests = passing;
            });
            expected = false;
          };
          testPassingTestsBuildCheck = {
            expr =
              evaluates
                (unitTestChecks {
                  subject = "nh";
                  kind = "settings";
                  tests = passing;
                }).nh-settings.drvPath;
            expected = true;
          };
          testFailingTestsFailCheck = {
            expr =
              evaluates
                (unitTestChecks {
                  subject = "nh";
                  kind = "settings";
                  tests = failing;
                }).nh-settings.drvPath;
            expected = false;
          };
        };
      };
    };
}
