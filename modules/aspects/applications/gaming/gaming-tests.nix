# Unit tests for the helpers in gaming.nix, run by `nix flake check`.
{ gameModsFolder, ... }:
{
  perSystem =
    {
      unitTestChecks,
      ...
    }:
    let
      # Just enough of a host for `gameModsFolder`: its Mods folder setting.
      hostWith = folder: { settings.applications.gaming.modsFolder = folder; };

      tests = {
        testGameModsFolderIsTheGameSubfolder = {
          expr = gameModsFolder (hostWith "/srv/games/mods") "psychonauts";
          expected = "/srv/games/mods/psychonauts";
        };
        testGameModsFolderNullWithoutHostFolder = {
          expr = gameModsFolder (hostWith null) "psychonauts";
          expected = null;
        };
      };
    in
    {
      checks = unitTestChecks {
        subject = "gaming";
        kind = "helpers";
        inherit tests;
      };
    };
}
