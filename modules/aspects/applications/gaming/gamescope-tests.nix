# Unit tests for the helpers in gamescope.nix, run by `nix flake check`.
{ scaledSize, gamescopeWrapper, ... }:
{
  perSystem =
    {
      pkgs,
      lib,
      unitTestChecks,
      ...
    }:
    let
      native = {
        width = 5120;
        height = 2160;
      };
      # The wrapper's args after the gamescope binary, up to `--`.
      argsOf = args: lib.tail (gamescopeWrapper ({ inherit pkgs; } // args));
      rejects = args: !(builtins.tryEval (builtins.deepSeq (argsOf args) null)).success;

      tests = {
        testScaledSizeRounds = {
          expr = scaledSize 0.85 native;
          expected = {
            width = 4352;
            height = 1836;
          };
        };
        testScaledSizeWholeFactor = {
          expr = scaledSize 2 native;
          expected = {
            width = 10240;
            height = 4320;
          };
        };
        testWrapperRenderScale = {
          expr = argsOf {
            output = native;
            renderScale = 0.85;
          };
          expected = [
            "-W"
            "5120"
            "-H"
            "2160"
            "-w"
            "4352"
            "-h"
            "1836"
            "--"
          ];
        };
        testWrapperRenderAndFlags = {
          expr = argsOf {
            render = {
              width = 1920;
              height = 1080;
            };
            flags = [ "-f" ];
          };
          expected = [
            "-w"
            "1920"
            "-h"
            "1080"
            "-f"
            "--"
          ];
        };
        testWrapperRejectsRenderWithRenderScale = {
          expr = rejects {
            output = native;
            render = native;
            renderScale = 2;
          };
          expected = true;
        };
        testWrapperRejectsRenderScaleWithoutOutput = {
          expr = rejects { renderScale = 2; };
          expected = true;
        };
      };
    in
    {
      checks = unitTestChecks {
        subject = "gamescope";
        kind = "helpers";
        inherit tests;
      };
    };
}
