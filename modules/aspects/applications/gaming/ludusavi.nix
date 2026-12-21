{ den, lib, ... }:
{
  den.aspects.applications.gaming.ludusavi.base = {
    homeManager = {
      services.ludusavi.enable = true;
    };
  };

  den.aspects.applications.gaming.ludusavi.daily-backup = {
    includes = [ den.aspects.applications.gaming.ludusavi.base ];

    settings.extraSteamLibraries = lib.mkOption {
      description = "Absolute paths of Steam library folders outside the user's Steam directory, backed up as Steam roots.";
      default = [ ];
      type = lib.types.listOf lib.types.externalPath;
      example = [ "/srv/games/SteamLibrary" ];
    };

    # `host` or `home.host`, whichever this home binds (docs/den-gotchas.md).
    homeManager =
      {
        config,
        home ? null,
        host ? home.host,
        ...
      }:
      let
        inherit (host.settings.applications.gaming.ludusavi.daily-backup) extraSteamLibraries;
      in
      {
        services.ludusavi = {
          backupNotification = true;
          frequency = "*-*-* 22:00:00";
          settings = {
            backup.path = "${config.xdg.stateHome}/backups/ludusavi";
            language = "en-US";
            restore.path = "${config.xdg.stateHome}/backups/ludusavi";
            roots = [
              {
                path = "${config.xdg.dataHome}/Steam";
                store = "steam";
              }
              {
                path = "${config.xdg.configHome}/heroic";
                store = "heroic";
              }
            ]
            ++ map (path: {
              inherit path;
              store = "steam";
            }) extraSteamLibraries;
            theme = "dark";
          };
        };
      };
  };
}
