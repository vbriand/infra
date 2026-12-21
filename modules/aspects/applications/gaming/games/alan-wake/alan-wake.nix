{ lib, gameModsFolder, ... }:
let
  game = "alan-wake";
in
{
  den.aspects.applications.gaming.games.${game}.homeManager =
    {
      config,
      home,
      pkgs,
      ...
    }:
    let
      gameMods = gameModsFolder home.host game;
    in
    {
      # https://www.nexusmods.com/alanwake/mods/12
      home.activation.extractAlanWakeCutscenes = lib.mkIf (gameMods != null) (
        config.lib.dag.entryAfter [ "writeBoundary" ] ''
          extracted="${gameMods}/extracted/remastered-cutscenes"
          if [ ! -f "$extracted/.done" ]; then
            run mkdir -p "$extracted"
            for zipfile in "${gameMods}/remastered-cutscenes/"*.zip; do
              run ${lib.getExe pkgs.unzip} -q -o "$zipfile" -d "$extracted"
            done
            run touch "$extracted/.done"
          fi
        ''
      );

      programs.steam.config.apps."108710" = {
        name = "Alan Wake";
        files.game = {
          place = {
            # Disable motion blur
            "shaders/build/pc".source = ./assets;
          }
          // lib.optionalAttrs (gameMods != null) {
            ".".source = config.lib.file.mkOutOfStoreSymlink "${gameMods}/extracted/remastered-cutscenes";
          };
          remove = [
            # Remove startup videos
            "data/videos/startup_mgs.bik"
            "data/videos/startup_remedy.bik"
          ];
        };
      };
    };
}
