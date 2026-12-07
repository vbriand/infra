# Unit tests for the nh aspect's settings, run by `nix flake check`.
{ den, settingsRejected, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      accepts =
        checkout: !(settingsRejected { inherit (den.aspects) nh; } { nh = { inherit checkout; }; });

      failures = lib.debug.runTests {
        testCheckoutAcceptsPathInHome = {
          expr = accepts "Projects/infra";
          expected = true;
        };
        testCheckoutRejectsAbsolutePath = {
          expr = accepts "/srv/infra";
          expected = false;
        };
        testCheckoutRejectsPathLeavingHome = {
          expr = accepts "../srv/infra";
          expected = false;
        };
        testCheckoutRejectsTildePath = {
          expr = accepts "~/Projects/infra";
          expected = false;
        };
      };
    in
    {
      checks.nh-settings =
        if failures == [ ] then
          pkgs.writeText "nh-settings-tests" "ok"
        else
          throw "nh settings tests failed:\n${lib.generators.toPretty { } failures}";
    };
}
