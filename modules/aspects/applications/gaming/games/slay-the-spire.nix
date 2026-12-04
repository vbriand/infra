{ gamescopeWrapper, ... }:
{
  den.aspects.applications.gaming.games.slay-the-spire = { home, ... }: {
    homeManager = { pkgs, ... }: {
      programs.steam.config.apps."646570" = {
        name = "Slay the Spire";
        compatTool = "steamlinuxruntime";
        wrappers = gamescopeWrapper {
          inherit pkgs;
          output = home.host.displays.main.modes.native;
          render = {
            width = 1920;
            height = 1080;
          };
          flags = [ "-f" ];
        };
      };
    };
  };
}
