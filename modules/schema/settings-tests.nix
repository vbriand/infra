# Unit tests for the helpers in settings.nix, run by `nix flake check`.
{ settingsOf, settingsRejected, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      str = lib.mkOption {
        type = lib.types.str;
        default = "default";
      };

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
          expr = settingsRejected { ghostty.homeManager = { }; } { ghostty.font = "mono"; };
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
        # The keys of den.aspects are always aspect names, even one that is
        # also a class's name.
        testTopLevelAspectNamedLikeAClassKeepsItsSettings = {
          expr = settingsOf { nixos.settings.channel = str; } { nixos.channel = "unstable"; };
          expected.nixos.channel = "unstable";
        };
        # Only class and quirk names are aspects at the root: den's structural
        # keys are skipped there too.
        testStructuralKeyAtTheRootIsSkipped = {
          expr = settingsOf { __marker.settings.internal = str; } { };
          expected = { };
        };
        # Inside an aspect, den reads such a key as the class's data, so its
        # settings would be dropped without a word.
        testNestedAspectNamedLikeAClassWithSettingsIsRejected = {
          expr = settingsRejected { services.nixos.settings.channel = str; } { };
          expected = true;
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
