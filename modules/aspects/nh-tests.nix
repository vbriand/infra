# Unit tests for the nh aspect's settings, run by `nix flake check`.
{ den, aspectSettingsType, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      # A user's nh settings with `checkout` set.
      settingsWith =
        checkout:
        (lib.evalModules {
          modules = [
            {
              options.settings = lib.mkOption {
                type = aspectSettingsType { inherit (den.aspects) nh; };
                default = { };
              };
              config.settings.nh.checkout = checkout;
            }
          ];
        }).config.settings.nh;
      accepts = checkout: (builtins.tryEval (builtins.deepSeq (settingsWith checkout) true)).success;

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
