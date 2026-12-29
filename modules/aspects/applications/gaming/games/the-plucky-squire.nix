{
  den.aspects.applications.gaming.games.the-plucky-squire.homeManager =
    { pkgs, ... }:
    let
      # Made for Bramble: The Mountain King, but its patterns match this game too:
      # https://steamcommunity.com/app/1627570/discussions/0/6633328470870824880/
      ultrawideFix = pkgs.fetchzip {
        url = "https://github.com/Lyall/UltrawidePatches/raw/82c17a60aeef3b7fca4b181d291b90708f891825/Bramble%20The%20Mountain%20King/BrambleTMK_SUWSF.zip";
        hash = "sha256-0xiYC+Jgnx8BkAs0dlqNYQw5JA5myaJ8atVXgdCwDL4=";
        stripRoot = false;
      };
      asiLoader = pkgs.fetchzip {
        url = "https://github.com/ThirteenAG/Ultimate-ASI-Loader/releases/download/v7.2.0/Ultimate-ASI-Loader_x64.zip";
        hash = "sha256-mPk8+yZrGNS4C5w9U1mJ0TmmSCAL8lbZOQMHBMiQAV4=";
        stripRoot = false;
      };
    in
    {
      programs.steam.config.apps."1627570" = {
        name = "The Plucky Squire";
        # Gameplay is pillarboxed to 16:9 without the fix
        files.game.place = {
          "Storybook/Binaries/Win64/SUWSF.asi".source =
            "${ultrawideFix}/Bramble_TMK/Binaries/Win64/SUWSF.asi";
          "Storybook/Binaries/Win64/SUWSF.ini".source =
            "${ultrawideFix}/Bramble_TMK/Binaries/Win64/SUWSF.ini";
          # Replaces the fix's own, older loader
          "Storybook/Binaries/Win64/winmm.dll".source = "${asiLoader}/dinput8.dll";
        };
        dllOverrides.winmm = "n,b";
      };
    };
}
