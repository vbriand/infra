{
  den.aspects.applications.development.vcs.better-commits = {
    homeManager =
      { pkgs, ... }:
      {
        home.packages = with pkgs; [
          better-commits
        ];

        home.file = {
          ".better-commits.json".source = ./better-commits.json;
        };
      };
  };
}
