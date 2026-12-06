{ lib, ... }:
{
  den.aspects.applications.media.kodi = {
    settings.tvheadend.host = lib.mkOption {
      description = ''
        Host of the tvheadend server used as Kodi's PVR backend, set on the
        host whose network reaches it. When null, no PVR config is installed.
      '';
      default = null;
      type = lib.types.nullOr lib.types.str;
      example = "tvheadend.local";
    };

    homeManager =
      {
        config,
        home,
        pkgs,
        ...
      }:
      let
        inherit (home.host.settings.applications.media.kodi.tvheadend) host;
        # Imported under the name home-manager gives a plain path source, so
        # the file lands at the store path `./kodi-pvr.hts.xml` would.
        pvrConfig = builtins.path {
          name = config.lib.strings.storeFileName "kodi-pvr.hts.xml";
          path = builtins.toFile "kodi-pvr.hts.xml" (
            builtins.replaceStrings [ "@host@" ] [ host ] (builtins.readFile ./kodi-pvr.hts.xml)
          );
        };
      in
      {
        programs.kodi = {
          enable = true;
          package = pkgs.kodi-gbm.withPackages (addOns: with addOns; [ pvr-hts ]);
        };

        home.file = lib.mkIf (host != null) {
          ".kodi/userdata/addon_data/pvr.hts/instance-settings-1.xml".source = pvrConfig;
        };
      };
  };
}
