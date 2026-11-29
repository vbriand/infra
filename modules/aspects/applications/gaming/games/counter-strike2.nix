{ gamescopeWrapper, ... }:
{
  den.aspects.applications.gaming.games.counter-strike2 = { home, ... }: {
    homeManager = { pkgs, ... }: {
      programs.steam.config.apps."730" = {
        name = "Counter-Strike 2";
        env.ENABLE_LAYER_MESA_ANTI_LAG = "1";
        wrappers = gamescopeWrapper {
          inherit pkgs;
          output = home.host.display;
          render = {
            width = 2560;
            height = 1440;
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
            "DP-1"
          ];
        };
        args = [
          "-sdlaudiodriver"
          "pipewire"
        ];
        allowDownloadsWhileRunning = "never";
      };
    };
  };
}
