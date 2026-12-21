{ lib, gameModsFolder, ... }:
let
  game = "alan-wakes-american-nightmare";
in
{
  # `host` or `home.host`, whichever this home binds (docs/den-gotchas.md).
  den.aspects.applications.gaming.games.${game}.homeManager =
    {
      config,
      home ? null,
      host ? home.host,
      pkgs,
      ...
    }:
    let
      gameMods = gameModsFolder host game;
    in
    {
      # https://www.nexusmods.com/alanwakesamericannightmare/mods/6
      home.activation.extractAlanWakesAmericanNightmareCutscenes = lib.mkIf (gameMods != null) (
        config.lib.dag.entryAfter [ "writeBoundary" ] ''
          extracted="${gameMods}/extracted/upscaled-cinematics"
          if [ ! -f "$extracted/.done" ]; then
            zipfile="${gameMods}/Upscaled Cinematics (HEAVY Version)-6-1-00-1738783601.zip"
            run mkdir -p "$extracted"
            run ${lib.getExe pkgs.unzip} -q -o "$zipfile" -d "$extracted"
            run touch "$extracted/.done"
          fi
        ''
      );

      programs.steam.config.apps."202750" = {
        name = "Alan Wake's American Nightmare";
        files.game = {
          place = lib.optionalAttrs (gameMods != null) {
            ".".source = config.lib.file.mkOutOfStoreSymlink "${gameMods}/extracted/upscaled-cinematics";
          };
          remove = [
            # Remove startup video
            "data/videos/startup_remedy.bik"
          ];
        };
      };
    };
}
