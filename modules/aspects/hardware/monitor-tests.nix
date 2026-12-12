# Unit tests for the monitor aspect's settings, run by `nix flake check`.
{ den, settingsRejected, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      accepts =
        games:
        !(settingsRejected { inherit (den.aspects) hardware; } {
          hardware.monitor.brightness = { inherit games; };
        });

      failures = lib.debug.runTests {
        testBrightnessAcceptsNull = {
          expr = accepts null;
          expected = true;
        };
        testBrightnessAcceptsZero = {
          expr = accepts 0;
          expected = true;
        };
        testBrightnessAcceptsFull = {
          expr = accepts 100;
          expected = true;
        };
        testBrightnessRejectsAboveFull = {
          expr = accepts 101;
          expected = false;
        };
        testBrightnessRejectsNegative = {
          expr = accepts (-1);
          expected = false;
        };
      };
    in
    {
      checks.monitor-settings =
        if failures == [ ] then
          pkgs.writeText "monitor-settings-tests" "ok"
        else
          throw "monitor settings tests failed:\n${lib.generators.toPretty { } failures}";
    };
}
