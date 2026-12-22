{ lib, gamescopeWrapper, ... }:
{
  # `host` or `home.host`, whichever this home binds (docs/den-gotchas.md).
  den.aspects.applications.gaming.games.counter-strike2.homeManager =
    {
      home ? null,
      host ? home.host,
      pkgs,
      ...
    }:
    {
      programs.steam.config.apps."730" = {
        name = "Counter-Strike 2";
        env.ENABLE_LAYER_MESA_ANTI_LAG = "1";
        wrappers = gamescopeWrapper {
          inherit pkgs;
          # Esports mode, or Native mode on a host without one; the
          # Main display is switched by hand for now (see #4).
          output = lib.defaultTo host.displays.main.modes.native host.displays.main.modes.esports;
          # 16:9 stretched to the output
          render = {
            width = 1920;
            height = 1080;
          };
          flags = [
            "-f"
            "-S"
            "stretch"
            "--force-grab-cursor"
            "--immediate-flips"
            "--backend"
            "wayland"
            "-O"
            host.displays.main.connector
          ];
        };
        args = [
          "-sdlaudiodriver"
          "pipewire"
        ];
        allowDownloadsWhileRunning = "never";
      };
    };
}
