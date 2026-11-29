{ gamescopeWrapper, ... }:
{
  den.aspects.applications.gaming.games.fallout76 = { home, ... }: {
    homeManager = { pkgs, ... }: {
      programs.steam.config.apps."1151340" = {
        name = "Fallout 76";
        wrappers = gamescopeWrapper {
          inherit pkgs;
          # Renders at the display's native size
          render = home.host.display;
          flags = [
            "-f"
            "--force-grab-cursor"
          ];
        };
      };
    };
  };
}
