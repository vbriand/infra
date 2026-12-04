{ gamescopeWrapper, ... }:
{
  den.aspects.applications.gaming.games.fallout76 = { home, ... }: {
    homeManager = { pkgs, ... }: {
      programs.steam.config.apps."1151340" = {
        name = "Fallout 76";
        wrappers = gamescopeWrapper {
          inherit pkgs;
          # Renders at the Native mode's size
          render = home.host.displays.main.modes.native;
          flags = [
            "-f"
            "--force-grab-cursor"
          ];
        };
      };
    };
  };
}
