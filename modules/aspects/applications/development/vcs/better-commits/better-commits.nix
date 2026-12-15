{
  den.aspects.applications.development.vcs.better-commits = {
    # better-commits has no home-manager module: this option stands in for one,
    # so shared aspects can guard on it, as fish's `ci` and `br` aliases do.
    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        options.programs.better-commits.enable = lib.mkEnableOption "better-commits";

        config = lib.mkMerge [
          { programs.better-commits.enable = lib.mkDefault true; }
          (lib.mkIf config.programs.better-commits.enable {
            home.packages = [ pkgs.better-commits ];
            home.file.".better-commits.json".source = ./better-commits.json;
          })
        ];
      };
  };
}
