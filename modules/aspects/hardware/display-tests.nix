# Unit tests for the display aspect's settings, run by `nix flake check`.
{ den, settingsRejected, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      accepts =
        games:
        !(settingsRejected { inherit (den.aspects) hardware; } {
          hardware.display.brightness = { inherit games; };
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
      checks.display-settings =
        if failures == [ ] then
          pkgs.writeText "display-settings-tests" "ok"
        else
          throw "display settings tests failed:\n${lib.generators.toPretty { } failures}";
    };
}
