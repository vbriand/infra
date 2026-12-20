# Unit tests for the GameMode aspect's settings, run by `nix flake check`.
{ den, settingsRejected, ... }:
{
  perSystem =
    {
      unitTestChecks,
      ...
    }:
    let
      accepts =
        games:
        !(settingsRejected { inherit (den.aspects) applications; } {
          applications.gaming.gamemode.brightness = { inherit games; };
        });

      tests = {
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
      checks = unitTestChecks {
        subject = "gamemode";
        kind = "settings";
        inherit tests;
      };
    };
}
