{ gamescopeWrapper, ... }:
{
  # `host` or `home.host`, whichever this home binds (docs/den-gotchas.md).
  den.aspects.applications.gaming.games.slay-the-spire.homeManager =
    {
      home ? null,
      host ? home.host,
      pkgs,
      ...
    }:
    {
      programs.steam.config.apps."646570" = {
        name = "Slay the Spire";
        compatTool = "steamlinuxruntime";
        wrappers = gamescopeWrapper {
          inherit pkgs;
          output = host.displays.main.modes.native;
          render = {
            width = 1920;
            height = 1080;
          };
          flags = [ "-f" ];
        };
      };
    };
}
