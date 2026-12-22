# Unit tests for the helper in home-defaults.nix, run by `nix flake check`.
{ bareHomeArgs, ... }:
{
  perSystem =
    { unitTestChecks, ... }:
    let
      tests = {
        testSingleLineArgsFail = {
          expr = bareHomeArgs {
            "applications/example.nix" = ''
              {
                den.aspects.applications.example.homeManager =
                  { config, home, ... }:
                  { };
              }
            '';
          };
          expected = [
            {
              file = "applications/example.nix";
              line = 3;
            }
          ];
        };
        testMultiLineArgsFail = {
          expr = bareHomeArgs {
            "applications/example.nix" = ''
              {
                den.aspects.applications.example.homeManager =
                  {
                    config,
                    home,
                    ...
                  }:
                  { };
              }
            '';
          };
          expected = [
            {
              file = "applications/example.nix";
              line = 5;
            }
          ];
        };
        testNamedArgsFail = {
          expr = bareHomeArgs {
            "applications/example.nix" = ''
              {
                one = { home, ... }@args: { };
                two =
                  {
                    home,
                    ...
                  }@args:
                  { };
              }
            '';
          };
          expected = [
            {
              file = "applications/example.nix";
              line = 2;
            }
            {
              file = "applications/example.nix";
              line = 5;
            }
          ];
        };
        testDefaultedHomePasses = {
          expr = bareHomeArgs {
            "applications/example.nix" = ''
              {
                den.aspects.applications.example.homeManager =
                  {
                    home ? null,
                    user ? home.user,
                    ...
                  }:
                  { };
                den.aspects.applications.other =
                  { home ? null, host ? home.host, ... }:
                  { };
              }
            '';
          };
          expected = [ ];
        };
        testBodyReadsAndOtherNamesPass = {
          expr = bareHomeArgs {
            "applications/example.nix" = ''
              { config, homeDirectory, ... }:
              {
                native = host.displays.main.modes.native or home.host.displays.main;
                inherit (home.user.settings.applications.example) secret;
                path = "''${config.home.homeDirectory}/x";
              }
            '';
          };
          expected = [ ];
        };
        testCommentPasses = {
          expr = bareHomeArgs {
            "applications/example.nix" = ''
              # Was `{ config, home, ... }:`, and took
              #   home,
              # }:
              { config, ... }: { }
            '';
          };
          expected = [ ];
        };
      };
    in
    {
      checks = unitTestChecks {
        subject = "home-defaults";
        kind = "helpers";
        inherit tests;
      };
    };
}
