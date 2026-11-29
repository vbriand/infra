{
  den.aspects.applications.gaming.games.broforce.homeManager = { pkgs, ... }: {
    programs.steam.config.apps."274190" = {
      name = "Broforce";
      # The native Linux version is incompatible with the ultrawide fixes
      compatTool = "Proton-GE";
      files.game = {
        place = {
          ".".source = pkgs.fetchzip {
            # https://github.com/p1xel8ted/UltrawideFixes/releases/tag/Broforce
            url = "https://github.com/p1xel8ted/UltrawideFixes/releases/download/Broforce/Broforce_v0.1.0_BepInEx.zip";
            hash = "sha256-1P8rEuKkPNYK7Fffgd0zsKQardqbpxHlQvrvCeF5vQA=";
            stripRoot = false;
          };
        };
      };
      dllOverrides.winhttp = "n,b";
      wrappers = [
        "gamemoderun"
      ];
    };
  };
}
