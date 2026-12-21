{ lib, gameModsFolder, ... }:
let
  game = "crisol-theater-of-idols";
in
{
  # `host` or `home.host`, whichever this home binds (docs/den-gotchas.md).
  den.aspects.applications.gaming.games.${game}.homeManager =
    {
      config,
      pkgs,
      home ? null,
      host ? home.host,
      ...
    }:
    let
      gameMods = gameModsFolder host game;
      extracted = "${gameMods}/extracted/yellow-markings-replaced";
    in
    {
      # https://www.nexusmods.com/crisoltheaterofidols/mods/14
      home.activation.extractCrisolYellowMarkingsReplaced = lib.mkIf (gameMods != null) (
        config.lib.dag.entryAfter [ "writeBoundary" ] ''
          extracted="${extracted}"
          if [ ! -f "$extracted/.done" ]; then
            zipfile="${gameMods}/CTOI-Yellow-Markings-Replaced-v.1 14 1 2026-11-10T06-39Z 5MAhZAYr5.zip"
            run mkdir -p "$extracted"
            # Only the game folder: the archive's ReadMe.txt stays out
            run ${lib.getExe pkgs.p7zip} x "$zipfile" -o"$extracted" CRToiPrototype -y
            run touch "$extracted/.done"
          fi
        ''
      );

      programs.steam.config.apps."1790930" = {
        name = "Crisol: Theater of Idols";
        # Merged into the game's own folder: adds Content/Paks/~mods
        files.game.place = lib.mkIf (gameMods != null) {
          "CRToiPrototype".source = config.lib.file.mkOutOfStoreSymlink "${extracted}/CRToiPrototype";
        };
      };
    };
}
