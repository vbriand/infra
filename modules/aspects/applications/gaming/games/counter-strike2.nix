{ lib, gamescopeWrapper, ... }:
{
  den.aspects.applications.gaming.games.counter-strike2 = { home, ... }: {
    homeManager = { pkgs, ... }: {
      programs.steam.config.apps."730" = {
        name = "Counter-Strike 2";
        env.ENABLE_LAYER_MESA_ANTI_LAG = "1";
        wrappers = gamescopeWrapper {
          inherit pkgs;
          # Esports mode, or Native mode on a host without one; the
          # Display is switched by hand for now (see #4).
          output = lib.defaultTo home.host.display.modes.native home.host.display.modes.esports;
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
            home.host.display.connector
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
