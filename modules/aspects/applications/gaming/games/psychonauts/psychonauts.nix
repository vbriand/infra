{
  lib,
  gamescopeWrapper,
  gameModsFolder,
  scaledSize,
  ...
}:
let
  game = "psychonauts";
  # Supersampled at twice the native mode's size
  renderScale = 2;
in
{
  den.aspects.applications.gaming.games.${game} =
    { home, ... }:
    let
      gameMods = gameModsFolder home.host game;
    in
    {
      homeManager = { config, pkgs, ... }: {
        # https://www.nexusmods.com/psychonauts/mods/21
        home.activation.extractPsychonautsShibanautsHdMod = lib.mkIf (gameMods != null) (
          config.lib.dag.entryAfter [ "writeBoundary" ] ''
            extracted="${gameMods}/extracted/shibanauts-hd-mod"
            if [ ! -f "$extracted/.done" ]; then
              zipfile="${gameMods}/Shibanauts HD Mod 21 8 2026-10-16T08-54Z KAN9XNOM7.7z"
              run mkdir -p "$extracted"
              run ${lib.getExe pkgs.p7zip} x "$zipfile" -o"$extracted" -y
              run touch "$extracted/.done"
            fi
          ''
        );

        # https://www.nexusmods.com/psychonauts/mods/21
        home.activation.extractPsychonautsHdCutscenes = lib.mkIf (gameMods != null) (
          config.lib.dag.entryAfter [ "writeBoundary" ] ''
            extracted="${gameMods}/extracted/hd-cutscenes"
            if [ ! -f "$extracted/.done" ]; then
              zipfile="${gameMods}/HD CUTSCENES - Optional 21 3 2026-06-23T23-32Z 86YpqYr0n.7z"
              run mkdir -p "$extracted"
              run ${lib.getExe pkgs.p7zip} x "$zipfile" -o"$extracted" -y
              for f in "$extracted/Cutscenes/Prerendered/"*.bik; do
                run mv "$f" "$(dirname $f)/$(basename "$f" | tr '[:upper:]' '[:lower:]')"
              done
              run touch "$extracted/.done"
            fi
          ''
        );

        programs.steam.config.apps."3830" = {
          name = "Psychonauts";
          compatTool = "proton_11";
          files.game = {
            place = {
              ".".source = pkgs.symlinkJoin {
                name = "psychonauts_mods";
                paths = [
                  (pkgs.fetchurl {
                    # https://gitlab.com/scrunguscrungus/astralathe
                    url = "https://gitlab.com/-/project/34250039/uploads/6f9bb111143e042a49c23e0f79bb38df/Astralathe-master-24fbe2d7.zip";
                    hash = "sha256-QVgkO2lSzIKvIqD8zQ9hs4Cu/PlgCKkSxXElbkPhzsc=";
                    recursiveHash = true;
                    downloadToTemp = true;
                    nativeBuildInputs = [ pkgs.p7zip ];

                    # The zip contains out-of-spec Windows backslashes for paths that fetchzip can't
                    # process, so we need to replace them with proper forward slashes before extracting it
                    postFetch = ''
                      # "7z rn" doesn't work if the zip file doesn't have an extension, so we need to add
                      # one as downloadToTemp = true; names $downloadedFile as "$TMPDIR/file", a full path
                      renamed="$downloadedFile.zip"
                      mv "$downloadedFile" "$renamed"
                      pairs=$(7z l "$renamed" | awk '{ n=$6 } n ~ /\\/ && n !~ /\\$/ { print n, gensub(/\\/,"/","g",n) }' | paste -s)
                      if [ -n "$pairs" ]; then
                          7z rn "$renamed" $pairs
                      fi
                      7z x "$renamed" -o"$out" -y
                      chmod 755 "$out"
                    '';
                  })
                  (pkgs.fetchzip {
                    # https://github.com/jdaniellee/psycho_fix
                    url = "https://github.com/user-attachments/files/30168036/psycho_fix.zip";
                    hash = "sha256-il+xr1HjmpNhP8vF/5vIpHy15nXle4Eb59mQdMJhttw=";
                    stripRoot = false;
                  })
                  (pkgs.fetchzip {
                    url = "https://github.com/lorenfa99/psychonauts-collectible-scout/releases/download/v0.2.2/CollectibleScout-0.2.2.zip";
                    hash = "sha256-QyCqyqA/pXBWDMhpvVImWMVSXcScBO6bLFBJFMO3kao=";
                    stripRoot = false;
                    postFetch = ''
                      mv "$out/CollectibleScout/astralathe_lua.lua" "$TMPDIR/"
                      rm -rf "$out"
                      mkdir "$out"
                      mv "$TMPDIR/astralathe_lua.lua" "$out/"
                    '';
                  })
                ];
              };
              "ModResource/Collectible Scout".source = pkgs.fetchzip {
                url = "https://github.com/lorenfa99/psychonauts-collectible-scout/releases/download/v0.2.2/CollectibleScout-0.2.2.zip";
                hash = "sha256-mlWYnaX691FjXRIUF6NmBnke6thcSJ0eYXprLPL6SAY=";
                stripRoot = false;
                postFetch = ''
                  rm "$out/CollectibleScout/astralathe_lua.lua"
                  mv "$out/CollectibleScout" "$TMPDIR/cs"
                  rm -rf "$out"
                  mv "$TMPDIR/cs" "$out"
                '';
              };
              "AudioSettings.ini".text = ''
                [AudioSettings]
                MasterVolume=1.000000
                FXVolume=1.000000
                MusicVolume=0.694123
                VoiceVolume=1.000000
                ShowSubtitles=false
                HardwareAccel=true
                UseEAX=false
                PacketSize=250
                MusicPacketSize=375
                PreloadVoice=true
              '';
              "DisplaySettings.ini".text = ''
                [DisplaySettings]
                ScreenWidth=${toString (scaledSize renderScale home.host.displays.main.modes.native).width}
                ScreenHeight=${toString (scaledSize renderScale home.host.displays.main.modes.native).height}
                FullScreen=true
                VSync=true
                FSAA=false
                FSFX=true
                AdvancedShading=true
                Shadows=true
                GammaCorrection=1.000000
              '';
            }
            // lib.optionalAttrs (gameMods != null) (
              let
                defaultCutscenesPaths = [
                  "WorkResource/Cutscenes/Prerendered/ASAH.bik"
                  "WorkResource/Cutscenes/Prerendered/ASCA.bik"
                  "WorkResource/Cutscenes/Prerendered/ASCD.bik"
                  "WorkResource/Cutscenes/Prerendered/ASEB_lose.bik"
                  "WorkResource/Cutscenes/Prerendered/ASEB_win.bik"
                  "WorkResource/Cutscenes/Prerendered/ASEE_lose.bik"
                  "WorkResource/Cutscenes/Prerendered/ASEE_win.bik"
                  "WorkResource/Cutscenes/Prerendered/ASEF_lose.bik"
                  "WorkResource/Cutscenes/Prerendered/ASEF_win.bik"
                  "WorkResource/Cutscenes/Prerendered/ASEG_lose.bik"
                  "WorkResource/Cutscenes/Prerendered/ASEG_win.bik"
                  "WorkResource/Cutscenes/Prerendered/ASET.bik"
                  "WorkResource/Cutscenes/Prerendered/ASIB.bik"
                  "WorkResource/Cutscenes/Prerendered/asie.bik"
                  "WorkResource/Cutscenes/Prerendered/ASIF.bik"
                  "WorkResource/Cutscenes/Prerendered/ASIG.bik"
                  "WorkResource/Cutscenes/Prerendered/ASIN.bik"
                  "WorkResource/Cutscenes/Prerendered/ASLS.bik"
                  "WorkResource/Cutscenes/Prerendered/ASLV.bik"
                  "WorkResource/Cutscenes/Prerendered/ASSH.bik"
                  "WorkResource/Cutscenes/Prerendered/ASSP.bik"
                  "WorkResource/Cutscenes/Prerendered/ASWV.bik"
                  "WorkResource/Cutscenes/Prerendered/BBLI.bik"
                  "WorkResource/Cutscenes/Prerendered/BullTossRaz_Rt.bik"
                  "WorkResource/Cutscenes/Prerendered/BVDO.bik"
                  "WorkResource/Cutscenes/Prerendered/bvin.bik"
                  "WorkResource/Cutscenes/Prerendered/BVOT.bik"
                  "WorkResource/Cutscenes/Prerendered/BVVI.bik"
                  "WorkResource/Cutscenes/Prerendered/CABD.bik"
                  "WorkResource/Cutscenes/Prerendered/CABV.bik"
                  "WorkResource/Cutscenes/Prerendered/CAEC_lose.bik"
                  "WorkResource/Cutscenes/Prerendered/CAEC_win.bik"
                  "WorkResource/Cutscenes/Prerendered/CAEM_lose.bik"
                  "WorkResource/Cutscenes/Prerendered/CAEM_win.bik"
                  "WorkResource/Cutscenes/Prerendered/CAIM.bik"
                  "WorkResource/Cutscenes/Prerendered/CAIO_2.bik"
                  "WorkResource/Cutscenes/Prerendered/CAIO.bik"
                  "WorkResource/Cutscenes/Prerendered/CALD.bik"
                  "WorkResource/Cutscenes/Prerendered/CALK.bik"
                  "WorkResource/Cutscenes/Prerendered/CALP.bik"
                  "WorkResource/Cutscenes/Prerendered/CALU.bik"
                  "WorkResource/Cutscenes/Prerendered/CANI.bik"
                  "WorkResource/Cutscenes/Prerendered/CASR.bik"
                  "WorkResource/Cutscenes/Prerendered/ClairVis_Archway.bik"
                  "WorkResource/Cutscenes/Prerendered/ClairVis_Guitar.bik"
                  "WorkResource/Cutscenes/Prerendered/ClairVis_Rose.bik"
                  "WorkResource/Cutscenes/Prerendered/ClairVis_TikiHut.bik"
                  "WorkResource/Cutscenes/Prerendered/ClairVis_Vine.bik"
                  "WorkResource/Cutscenes/Prerendered/clairvoyancemeritbadge.bik"
                  "WorkResource/Cutscenes/Prerendered/confusionmeritbadge.bik"
                  "WorkResource/Cutscenes/Prerendered/DFLogo.bik"
                  "WorkResource/Cutscenes/Prerendered/Dracogen.bik"
                  "WorkResource/Cutscenes/Prerendered/FINI.bik"
                  "WorkResource/Cutscenes/Prerendered/FirestartingMeritBadge.bik"
                  "WorkResource/Cutscenes/Prerendered/Gameplay.bik"
                  "WorkResource/Cutscenes/Prerendered/INTRO.bik"
                  "WorkResource/Cutscenes/Prerendered/InvisibilityMeritBadge.bik"
                  "WorkResource/Cutscenes/Prerendered/LevitationMeritBadge.bik"
                  "WorkResource/Cutscenes/Prerendered/LLBF.bik"
                  "WorkResource/Cutscenes/Prerendered/LLBT.bik"
                  "WorkResource/Cutscenes/Prerendered/LLEL_lose.bik"
                  "WorkResource/Cutscenes/Prerendered/LLEL_win.bik"
                  "WorkResource/Cutscenes/Prerendered/LLIL.bik"
                  "WorkResource/Cutscenes/Prerendered/LLLV.bik"
                  "WorkResource/Cutscenes/Prerendered/lo_breakingnews.bik"
                  "WorkResource/Cutscenes/Prerendered/LOIN.bik"
                  "WorkResource/Cutscenes/Prerendered/louc.bik"
                  "WorkResource/Cutscenes/Prerendered/LOVE.bik"
                  "WorkResource/Cutscenes/Prerendered/LOZ1.bik"
                  "WorkResource/Cutscenes/Prerendered/LOZ2.bik"
                  "WorkResource/Cutscenes/Prerendered/MajescoLogo.bik"
                  "WorkResource/Cutscenes/Prerendered/marksmanshipbadge.bik"
                  "WorkResource/Cutscenes/Prerendered/MCBI.bik"
                  "WorkResource/Cutscenes/Prerendered/MCFU.bik"
                  "WorkResource/Cutscenes/Prerendered/MCVI.bik"
                  "WorkResource/Cutscenes/Prerendered/MMDD.bik"
                  "WorkResource/Cutscenes/Prerendered/MMDF.bik"
                  "WorkResource/Cutscenes/Prerendered/MMDM.bik"
                  "WorkResource/Cutscenes/Prerendered/NIBL.bik"
                  "WorkResource/Cutscenes/Prerendered/NICE.bik"
                  "WorkResource/Cutscenes/Prerendered/NID1.bik"
                  "WorkResource/Cutscenes/Prerendered/NID2.bik"
                  "WorkResource/Cutscenes/Prerendered/nien.bik"
                  "WorkResource/Cutscenes/Prerendered/NIIN.bik"
                  "WorkResource/Cutscenes/Prerendered/nivi.bik"
                  "WorkResource/Cutscenes/Prerendered/RazOnBull.bik"
                  "WorkResource/Cutscenes/Prerendered/saco.bik"
                  "WorkResource/Cutscenes/Prerendered/SACU_Caulder2Shoe.bik"
                  "WorkResource/Cutscenes/Prerendered/SACU_Crib2Caulder.bik"
                  "WorkResource/Cutscenes/Prerendered/SACU_Face1.bik"
                  "WorkResource/Cutscenes/Prerendered/SACU_Face1_implosion.bik"
                  "WorkResource/Cutscenes/Prerendered/SACU_Face2.bik"
                  "WorkResource/Cutscenes/Prerendered/SACU_Face2_implosion.bik"
                  "WorkResource/Cutscenes/Prerendered/SACU_Face3.bik"
                  "WorkResource/Cutscenes/Prerendered/SACU_Face3_implosion.bik"
                  "WorkResource/Cutscenes/Prerendered/SACU_Face6.bik"
                  "WorkResource/Cutscenes/Prerendered/SACU_Face6_implosion.bik"
                  "WorkResource/Cutscenes/Prerendered/SACU_Shoe2Factory.bik"
                  "WorkResource/Cutscenes/Prerendered/SAES_lose.bik"
                  "WorkResource/Cutscenes/Prerendered/SAES_win.bik"
                  "WorkResource/Cutscenes/Prerendered/SAIN_1.bik"
                  "WorkResource/Cutscenes/Prerendered/SAIN_2.bik"
                  "WorkResource/Cutscenes/Prerendered/SAIS.bik"
                  "WorkResource/Cutscenes/Prerendered/SAMC.bik"
                  "WorkResource/Cutscenes/Prerendered/SLAC.bik"
                  "WorkResource/Cutscenes/Prerendered/SLBT.bik"
                  "WorkResource/Cutscenes/Prerendered/SLIN_1.bik"
                  "WorkResource/Cutscenes/Prerendered/slin3.bik"
                  "WorkResource/Cutscenes/Prerendered/TelekinesisMeritBadge.bik"
                  "WorkResource/Cutscenes/Prerendered/THBF.bik"
                  "WorkResource/Cutscenes/Prerendered/THBI.bik"
                  "WorkResource/Cutscenes/Prerendered/THFP.bik"
                  "WorkResource/Cutscenes/Prerendered/transgaming.bik"
                ];

              in
              {
                "ModResource/Shibanauts HD Mod".source =
                  config.lib.file.mkOutOfStoreSymlink "${gameMods}/extracted/shibanauts-hd-mod/Shibanauts HD Mod";
              }
              //
                lib.genAttrs (lib.remove "WorkResource/Cutscenes/Prerendered/DFLogo.bik" defaultCutscenesPaths)
                  (path: {
                    source = config.lib.file.mkOutOfStoreSymlink "${gameMods}/extracted/hd-cutscenes/Cutscenes/Prerendered/${lib.toLower (baseNameOf path)}";
                  })
            )
            // (lib.genAttrs' [ 1 2 3 ] (
              profileNb:
              lib.attrsets.nameValuePair
                ("profiles/profile ${toString profileNb}/Profile ${toString profileNb}- Raz.ini")
                ({
                  source = ./assets/Profile.ini;
                })
            ));

            remove = [
              # Remove startup video
              "WorkResource/Cutscenes/Prerendered/DFLogo.bik"
            ];
          };
          # Needed for Astralathe
          dllOverrides.dsound = "n,b";
          # Needed for psycho fix
          dllOverrides.dinput8 = "n,b";
          wrappers = gamescopeWrapper {
            inherit pkgs;
            output = home.host.displays.main.modes.native;
            inherit renderScale;
            flags = [
              "-r"
              "60"
              "-f"
              "--force-grab-cursor"
            ];
          };
        };
      };
    };
}
