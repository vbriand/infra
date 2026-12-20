# Unit tests for the nh aspect's settings, run by `nix flake check`.
{ den, settingsRejected, ... }:
{
  perSystem =
    {
      unitTestChecks,
      ...
    }:
    let
      accepts =
        checkout: !(settingsRejected { inherit (den.aspects) nh; } { nh = { inherit checkout; }; });

      tests = {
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
      checks = unitTestChecks {
        subject = "nh";
        kind = "settings";
        inherit tests;
      };
    };
}
