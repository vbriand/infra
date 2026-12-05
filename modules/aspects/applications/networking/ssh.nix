{
  den.aspects.applications.networking.ssh = {
    homeManager = {
      programs.ssh = {
        enable = true;
        enableDefaultConfig = false;
        matchBlocks = {
          "github" = {
            host = "github.com";
            identitiesOnly = true;
            identityFile = [
              "~/.ssh/id_ed25519"
            ];
          };
        };
      };
    };
  };
}
