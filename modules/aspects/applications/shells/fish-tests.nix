# Unit tests for fish's shortcuts, set only in a home that has their command,
# run by `nix flake check`.
{ den, inputs, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      inherit (den.aspects.applications) shells development;

      # A bare home-manager home with fish and `modules`, without den.
      homeWith =
        modules:
        (inputs.home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            shells.fish.homeManager
            {
              home = {
                username = "test";
                homeDirectory = "/home/test";
                stateVersion = "25.05";
              };
            }
          ]
          ++ modules;
        }).config;

      shortcuts =
        config: lib.attrNames (config.programs.fish.shellAliases // config.programs.fish.shellAbbrs);
      hasAll = names: config: lib.all (name: lib.elem name (shortcuts config)) names;
      hasAny = names: config: lib.any (name: lib.elem name (shortcuts config)) names;

      gitAbbrs = [
        "ga"
        "gs"
        "gwr"
      ];
      betterCommitsAliases = [
        "ci"
        "br"
      ];
      nhAbbrs = [
        "nhs"
        "nos"
      ];

      bare = homeWith [ ];
      withGit = homeWith [ { programs.git.enable = true; } ];
      withBetterCommits = homeWith [ development.vcs.better-commits.homeManager ];

      failures = lib.debug.runTests {
        testBareHomeHasOnlyUnguardedShortcuts = {
          expr = shortcuts bare;
          expected = [ "-" ];
        };
        testBatHomeAliasesCat = {
          expr = (homeWith [ { programs.bat.enable = true; } ]).programs.fish.shellAliases;
          expected.cat = "bat";
        };
        testNhHomeHasNhAbbreviations = {
          expr = hasAll nhAbbrs (homeWith [ { programs.nh.enable = true; } ]);
          expected = true;
        };
        testGitHomeHasGitAbbreviations = {
          expr = hasAll gitAbbrs withGit;
          expected = true;
        };
        testGitHomeHasNoBetterCommitsAliases = {
          expr = hasAny betterCommitsAliases withGit;
          expected = false;
        };
        testBetterCommitsHomeHasItsAliases = {
          expr = withBetterCommits.programs.fish.shellAliases;
          expected = {
            ci = "better-commits";
            br = "better-branch";
          };
        };
        testBetterCommitsHomeInstallsIt = {
          expr = lib.elem pkgs.better-commits withBetterCommits.home.packages;
          expected = true;
        };
        testDisabledBetterCommitsInstallsNothing = {
          expr =
            let
              config = homeWith [
                development.vcs.better-commits.homeManager
                { programs.better-commits.enable = false; }
              ];
            in
            {
              package = lib.elem pkgs.better-commits config.home.packages;
              file = config.home.file ? ".better-commits.json";
              aliases = hasAny betterCommitsAliases config;
            };
          expected = {
            package = false;
            file = false;
            aliases = false;
          };
        };
      };
    in
    {
      checks.fish-shortcuts =
        if failures == [ ] then
          pkgs.writeText "fish-shortcuts-tests" "ok"
        else
          throw "fish shortcuts tests failed:\n${lib.generators.toPretty { } failures}";
    };
}
