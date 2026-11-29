{ lib, ... }:
{
  den.aspects.applications.gaming.games.fallout76 = { home, ... }: {
    homeManager = { pkgs, ... }: {
      programs.steam.config.apps."1151340" = {
        name = "Fallout 76";
        wrappers = [
          (lib.getExe pkgs.gamescope)
          "-w"
          (toString home.host.display.width)
          "-h"
          (toString home.host.display.height)
          "-f"
          "--force-grab-cursor"
          "--"
          "gamemoderun"
        ];
      };
    };
  };
}
