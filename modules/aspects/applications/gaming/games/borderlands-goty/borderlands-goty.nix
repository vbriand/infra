{
  # `host` or `home.host`, whichever this home binds (docs/den-gotchas.md).
  den.aspects.applications.gaming.games.borderlands-goty.homeManager =
    {
      home ? null,
      host ? home.host,
      pkgs,
      ...
    }:
    {
      programs.steam.config.apps."8980" = {
        name = "Borderlands GOTY";
        files = {
          game.place = {
            ".".source = pkgs.symlinkJoin {
              name = "borderlands_goty_sdk_mods";
              paths = [
                (pkgs.fetchzip {
                  # https://github.com/bl-sdk/willow1-mod-manager/
                  url = "https://github.com/bl-sdk/willow1-mod-manager/releases/download/v2.3/bl1-sdk.zip";
                  hash = "sha256-zEoaFir6Wuy9H8iKbchnoksJKSW/wrbyFmxSH3DxMd8=";
                  stripRoot = false;
                })
                (pkgs.fetchzip {
                  # https://bl-sdk.github.io/willow1-mod-db/mods/fovandsprintrotationfix/
                  url = "https://github.com/MOW531/MOW531-BL1-SDK-Mods/raw/refs/heads/main/Permanent%20FOV%20and%20sprint%20rotation%20fix/FOV%20and%20sprint%20rotation%20fix.zip";
                  hash = "sha256-EQ8J92TJb91rAxdl2tARpo0JJSILrxLmHWo6Unw3sK0=";
                  stripRoot = false;
                })
                (pkgs.fetchzip {
                  # https://bl-sdk.github.io/willow1-mod-db/mods/dlcfasttravelsdk/
                  url = "https://github.com/RedxYeti/Yeti-BL1-SDK-Mods/raw/refs/heads/main/DLCFastTravelSDK/DLCFastTravelSDK.zip";
                  hash = "sha256-gQoRkKpqp+9NINtkeDdipquiGE3bxW6ECRCGaB8XzbQ=";
                  stripRoot = true;
                })
              ];
            };
            "sdk_mods/NoBackpackLimit.sdkmod".source = pkgs.fetchurl {
              # https://bl-sdk.github.io/willow1-mod-db/mods/nobackpacklimit/
              url = "https://github.com/EerieGoesD/borderlands-1-goty-mods/raw/refs/heads/main/NoBackpackLimit/NoBackpackLimit.sdkmod";
              hash = "sha256-MljfFjsBdbijFQljkBRl7uASwFJdJLS9jSf5mhOMvfg=";
            };
            "sdk_mods/QuickUseVendors.sdkmod".source = pkgs.fetchurl {
              # https://bl-sdk.github.io/willow1-mod-db/mods/quickusevendors/
              url = "https://github.com/RedxYeti/Yeti-BL1-SDK-Mods/raw/refs/heads/main/QuickUseVendors/QuickUseVendors.sdkmod";
              hash = "sha256-Uv+lbjo7crI/pCUypeZLDtVyrdXFuQCmBSYHi21Uz54=";
            };
            "sdk_mods/rys_qol.sdkmod".source = pkgs.fetchurl {
              # https://bl-sdk.github.io/willow1-mod-db/mods/rys-qol/
              url = "https://raw.githubusercontent.com/Ry0511/my_bl1_sdk_mods/refs/heads/master/packaged/rys_qol.sdkmod";
              hash = "sha256-dPmRUh7sM5S267juaGwrSqevA4fOFPXdlLFSfU2ywFQ=";
            };
            "sdk_mods/settings" = {
              source = ./assets/sdk_mods_settings;
              mode = "seed";
            };
          };
          prefix.patch = {
            "drive_c/users/steamuser/Documents/my games/borderlands/WillowGame/Config/WillowEngine.ini" = {
              format = "ini";
              content = {
                "Engine.GameEngine" = {
                  bSmoothFrameRate = true;
                  MinSmoothedFrameRate = 22;
                  MaxSmoothedFrameRate = host.displays.main.modes.native.refreshRate;
                };
                VoIP.bHasVoiceEnabled = false;
                SystemSettings = {
                  Fullscreen = true;
                  MaxShadowResolution = 4096;
                  ResX = host.displays.main.modes.native.width;
                  ResY = host.displays.main.modes.native.height;
                };
              };
            };
            "drive_c/users/steamuser/Documents/my games/borderlands/WillowGame/Config/WillowInput.ini" = {
              format = "ini";
              content = {
                "Engine.Console".ConsoleKey = "F9";
                "Engine.PlayerInput".bEnableMouseSmoothing = false;
              };
            };
          };
        };
        dllOverrides.dsound = "n,b";
        args = [
          "-nostartupmovies"
          "-nosplash"
        ];
      };
    };
}
