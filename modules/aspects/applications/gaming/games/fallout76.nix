{ gamescopeWrapper, ... }:
{
  # `host` or `home.host`, whichever this home binds (docs/den-gotchas.md).
  den.aspects.applications.gaming.games.fallout76.homeManager =
    {
      home ? null,
      host ? home.host,
      pkgs,
      ...
    }:
    {
      programs.steam.config.apps."1151340" = {
        name = "Fallout 76";
        wrappers = gamescopeWrapper {
          inherit pkgs;
          # Renders at the Native mode's size
          render = host.displays.main.modes.native;
          flags = [
            "-f"
            "--force-grab-cursor"
          ];
        };
      };
    };
}
