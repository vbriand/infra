# Unit tests for the helpers in sops-includes.nix, run by `nix flake check`.
{ sopsUsesWithoutSecrets, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      # An include as den gives it: its namespace in `meta.aspect-chain` and its
      # bare `name`, while `meta.name` may be a location such as
      # "den.aspects.hogwarts.includes.[definition 1-entry 9]".
      include = chain: name: {
        inherit name;
        meta = {
          aspect-chain = chain;
          name = "den.aspects.host.includes.[definition 1-entry 1]";
        };
      };
      # An include den gives no `name`, with its bare name in `meta.name`, as
      # boilr's include of steamgriddb.
      metaInclude = chain: name: {
        meta = {
          aspect-chain = chain;
          inherit name;
        };
      };

      aspects = {
        secrets.passwords = { };
        applications.networking.syncthing = { };
        applications.networking.ssh.includes = [
          (include [ ] "secrets")
          # A policy or guard, which names no aspect.
          (_: [ ])
          # An include with no name, as some of den's batteries.
          { meta.aspect-chain = [ ]; }
        ];
        hardware.display.includes = [ (include [ "secrets" ] "passwords") ];
        hardware.audio.includes = [ (metaInclude [ ] "secrets") ];
      };

      failures = lib.debug.runTests {
        testUseWithoutIncludeFails = {
          expr = sopsUsesWithoutSecrets aspects {
            "applications/networking/syncthing.nix" = "sops.secrets.\${keySecret} = { };";
          };
          expected = [ "applications/networking/syncthing.nix" ];
        };
        testMultiLineUseWithoutIncludeFails = {
          expr = sopsUsesWithoutSecrets aspects {
            "applications/networking/syncthing.nix" = ''
              {
                services.syncthing.enable = true;
                sops = lib.mkIf (keySecret != null) {
                  secrets.''${keySecret} = { };
                };
              }
            '';
          };
          expected = [ "applications/networking/syncthing.nix" ];
        };
        testUseWithIncludePasses = {
          expr = sopsUsesWithoutSecrets aspects {
            "applications/networking/ssh.nix" = ''
              {
                sops.secrets.''${keySecret}.path = "~/.ssh/id_ed25519";
              }
            '';
          };
          expected = [ ];
        };
        testNestedIncludePasses = {
          expr = sopsUsesWithoutSecrets aspects {
            "hardware/display.nix" = "sops.secrets.x = { };";
          };
          expected = [ ];
        };
        testMetaNamedIncludePasses = {
          expr = sopsUsesWithoutSecrets aspects {
            "hardware/audio.nix" = "sops.secrets.x = { };";
          };
          expected = [ ];
        };
        testReadWithoutIncludeFails = {
          expr = sopsUsesWithoutSecrets aspects {
            "applications/networking/syncthing.nix" = "key = config.sops.placeholder.\${keySecret};";
          };
          expected = [ "applications/networking/syncthing.nix" ];
        };
        # Prose and sops-nix's name are not uses of the option.
        testMentionsAreNoUse = {
          expr = sopsUsesWithoutSecrets aspects {
            "applications/networking/syncthing.nix" = ''
              description = "sops key name of the device key";
              After = [ "sops-nix.service" ];
              imports = [ inputs.sops-nix.homeManagerModules.sops ];
            '';
          };
          expected = [ ];
        };
        # `secrets` declares the option, and nests `secrets.passwords`.
        testSecretsOwnFilePasses = {
          expr = sopsUsesWithoutSecrets aspects {
            "secrets.nix" = "sops.defaultSopsFile = file;";
          };
          expected = [ ];
        };
      };
    in
    {
      checks.sops-includes-helpers =
        if failures == [ ] then
          pkgs.writeText "sops-includes-helpers-tests" "ok"
        else
          throw "sops-includes helpers tests failed:\n${lib.generators.toPretty { } failures}";
    };
}
