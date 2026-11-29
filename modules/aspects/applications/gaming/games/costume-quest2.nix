{
  den.aspects.applications.gaming.games.costume-quest2.homeManager = {
    programs.steam.config.apps."275180" = {
      name = "Costume Quest 2";
      # Native Linux version is selected by default but has some issues, thus Proton needs to be forced
      compatTool = "Proton-GE";
      wrappers = [
        "gamemoderun"
      ];
    };
  };
}
