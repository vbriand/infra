# Unit tests for the helpers in settings-reads.nix, run by `nix flake check`.
{
  settingsReadsIn,
  aspectPathOf,
  foreignSettingsReads,
  includedAspectPaths,
  den,
  ...
}:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      include = chain: name: {
        meta = {
          aspect-chain = chain;
          inherit name;
        };
      };

      aspects = {
        applications.gaming = {
          steam.includes = [
            (include [ "applications" "gaming" ] "steamgriddb")
            # A policy or guard, which names no aspect.
            (_: [ ])
          ];
          steamgriddb = { };
        };
        hardware.display = { };
        # An include as den gives one from a top-level aspect's list: its bare
        # `name`, while `meta.name` is a location.
        hardware.audio.includes = [
          {
            name = "display";
            meta = {
              aspect-chain = [ "hardware" ];
              name = "den.aspects.hogwarts.includes.[definition 1-entry 9]";
            };
          }
        ];
      };

      failures = lib.debug.runTests {
        testReadsThroughUserAndHost = {
          expr = settingsReadsIn ''
            inherit (home.user.settings.applications.gaming.steam) userIdSecret;
            root = home.host.settings.applications.gaming.modsFolder;
          '';
          expected = [
            "applications.gaming.steam"
            "applications.gaming.modsFolder"
          ];
        };
        # A placeholder in a comment is not a read.
        testPlaceholderIsNoRead = {
          expr = settingsReadsIn "read `home.user.settings.<path>`";
          expected = [ ];
        };
        testFileNamesItsAspect = {
          expr = aspectPathOf "applications/gaming/steam.nix";
          expected = "applications.gaming.steam";
        };
        testFolderFileNamesItsFolder = {
          expr = aspectPathOf "applications/development/vcs/git/git.nix";
          expected = "applications.development.vcs.git";
        };
        testTopLevelFile = {
          expr = aspectPathOf "nh.nix";
          expected = "nh";
        };
        testOwnAndNestedReadsPass = {
          expr = foreignSettingsReads aspects {
            "applications/gaming/steam.nix" = ''
              home.user.settings.applications.gaming.steam.userIdSecret
              home.user.settings.applications.gaming.steam.nested.knob
            '';
          };
          expected = [ ];
        };
        testIncludedReadPasses = {
          expr = foreignSettingsReads aspects {
            "applications/gaming/steam.nix" = "home.user.settings.applications.gaming.steamgriddb";
          };
          expected = [ ];
        };
        testIncludeNamedByNamePasses = {
          expr = foreignSettingsReads aspects {
            "hardware/audio.nix" = "home.host.settings.hardware.display.connector";
          };
          expected = [ ];
        };
        testForeignReadFails = {
          expr = foreignSettingsReads aspects {
            "applications/gaming/steam.nix" = "home.user.settings.hardware.display.brightness";
          };
          expected = [
            {
              file = "applications/gaming/steam.nix";
              read = "hardware.display.brightness";
            }
          ];
        };
        # A sibling sharing a prefix is not nested in the aspect.
        testPrefixSiblingFails = {
          expr = foreignSettingsReads aspects {
            "applications/gaming/steam.nix" = "home.user.settings.applications.gaming.steamgriddbx";
          };
          expected = [
            {
              file = "applications/gaming/steam.nix";
              read = "applications.gaming.steamgriddbx";
            }
          ];
        };
        # Including an aspect doesn't let its includer read a parent's settings.
        testParentReadFails = {
          expr = foreignSettingsReads aspects {
            "applications/gaming/steam.nix" = "home.host.settings.applications.gaming.modsFolder";
          };
          expected = [
            {
              file = "applications/gaming/steam.nix";
              read = "applications.gaming.modsFolder";
            }
          ];
        };
        # A guard such as `whenSteam` carries `meta.aspect-chain = null`.
        testGuardIsSkipped = {
          expr = includedAspectPaths {
            guarded.includes = [
              {
                name = "<when>";
                meta.aspect-chain = null;
              }
              (include [ "hardware" ] "display")
            ];
          } "guarded";
          expected = [ "hardware.display" ];
        };
        # Against den itself, so a den update that reshapes includes goes red.
        testRealGuardIsSkipped = {
          expr = lib.elem "desktops.plasma" (includedAspectPaths den.aspects "valou.provides.hogwarts");
          expected = true;
        };
        testRealTopLevelListIncludesNested = {
          expr = lib.elem "secrets.passwords" (includedAspectPaths den.aspects "host-base");
          expected = true;
        };
        testRealNestedListIncludes = {
          expr = lib.all (path: lib.elem path (includedAspectPaths den.aspects "applications.gaming.boilr")) [
            "applications.gaming.steamgriddb"
            "secrets"
          ];
          expected = true;
        };
      };
    in
    {
      checks.settings-reads-helpers =
        if failures == [ ] then
          pkgs.writeText "settings-reads-helpers-tests" "ok"
        else
          throw "settings-reads helpers tests failed:\n${lib.generators.toPretty { } failures}";
    };
}
