{ lib, ... }:
{
  den.aspects.applications.gaming.games.slay-the-spire = { home, ... }: {
    homeManager = { pkgs, ... }: {
      programs.steam.config.apps."646570" = {
        name = "Slay the Spire";
        compatTool = "steamlinuxruntime";
        wrappers = [
          (lib.getExe pkgs.gamescope)
          "-W"
          (toString home.host.display.width)
          "-H"
          (toString home.host.display.height)
          "-w"
          "1920"
          "-h"
          "1080"
          "-f"
          "--"
          "gamemoderun"
        ];
      };
    };
  };
}
