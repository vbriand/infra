# Unit tests for the helpers in gaming.nix, run by `nix flake check`.
{ gameModsFolder, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      # Just enough of a home for `gameModsFolder`: its host's Mods folder setting.
      homeWith = folder: { host.settings.applications.gaming.modsFolder = folder; };

      failures = lib.debug.runTests {
        testGameModsFolderIsTheGameSubfolder = {
          expr = gameModsFolder (homeWith "/mnt/games/mods") "psychonauts";
          expected = "/mnt/games/mods/psychonauts";
        };
        testGameModsFolderNullWithoutHostFolder = {
          expr = gameModsFolder (homeWith null) "psychonauts";
          expected = null;
        };
      };
    in
    {
      checks.gaming-helpers =
        if failures == [ ] then
          pkgs.writeText "gaming-helpers-tests" "ok"
        else
          throw "gaming helper tests failed:\n${lib.generators.toPretty { } failures}";
    };
}
