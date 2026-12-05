# Unit tests for the helpers in settings.nix, run by `nix flake check`.
{ aspectSettingsType, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      str = lib.mkOption {
        type = lib.types.str;
        default = "default";
      };

      # The settings an entity gets for the aspect tree `aspects`, with
      # `values` set on it.
      settingsOf =
        aspects: values:
        (lib.evalModules {
          modules = [
            {
              options.settings = lib.mkOption {
                type = aspectSettingsType aspects;
                default = { };
              };
              config.settings = values;
            }
          ];
        }).config.settings;
      rejects =
        aspects: values: !(builtins.tryEval (builtins.deepSeq (settingsOf aspects values) null)).success;

      failures = lib.debug.runTests {
        testPathMirrorsAspectPath = {
          expr = settingsOf { applications.gaming.steam.settings.apiKeySecret = str; } {
            applications.gaming.steam.apiKeySecret = "steam/key";
          };
          expected.applications.gaming.steam.apiKeySecret = "steam/key";
        };
        # An aspect can carry settings and also hold aspects that do.
        testNestedAspects = {
          expr = settingsOf {
            vcs = {
              settings.remote = str;
              git.settings.email = str;
            };
          } { vcs.git.email = "jane@example.com"; };
          expected.vcs = {
            remote = "default";
            git.email = "jane@example.com";
          };
        };
        testModuleShapedSettings = {
          expr = settingsOf {
            git.settings = {
              options.email = str;
              config.email = "set by the aspect";
            };
          } { };
          expected.git.email = "set by the aspect";
        };
        testAspectsWithoutSettingsAddNothing = {
          expr = settingsOf {
            git.settings.email = str;
            ghostty.homeManager.programs.ghostty.enable = true;
            gaming.steam.nixos = { };
          } { };
          expected.git.email = "default";
        };
        testSettingOnAnAspectWithoutSettingsIsRejected = {
          expr = rejects { ghostty.homeManager = { }; } { ghostty.font = "mono"; };
          expected = true;
        };
        # A `settings` key inside class content or a structural key is not
        # an aspect's settings.
        testClassAndStructuralKeysAreSkipped = {
          expr = settingsOf {
            git = {
              homeManager.programs.git.settings.user = str;
              provides.hogwarts.settings.host = str;
              __marker.settings.internal = str;
            };
          } { };
          expected = { };
        };
      };
    in
    {
      checks.settings-helpers =
        if failures == [ ] then
          pkgs.writeText "settings-helpers-tests" "ok"
        else
          throw "settings helper tests failed:\n${lib.generators.toPretty { } failures}";
    };
}
