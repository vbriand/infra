# Unit tests for the helpers in aspects.nix, run by `nix flake check`.
{
  aspectsWithContent,
  aspectTree,
  droppedNixosContent,
  reachedAspectPaths,
  isLocalAspect,
  den,
  ...
}:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      node = identity: includes: { inherit identity includes; };
      include = chain: name: {
        inherit name;
        meta.aspect-chain = chain;
      };

      dropped =
        aspects:
        droppedNixosContent {
          # fish has a `nixos` side in every case.
          aspects = lib.recursiveUpdate { applications.shells.fish.nixos = { }; } aspects;
          hostUsers.hogwarts = [ "valou" ];
          isLocal = _: true;
        };

      failures = lib.debug.runTests {
        testClassContentCounts = {
          expr = aspectsWithContent {
            hardware.audio.nixos.services.pipewire.enable = true;
          };
          expected = [ "hardware/audio" ];
        };
        # A namespace only holds other aspects.
        testNamespacesHaveNoContent = {
          expr = aspectsWithContent {
            applications.shells.fish.homeManager = { };
          };
          expected = [ "applications/shells/fish" ];
        };
        testIncludesCount = {
          expr = aspectsWithContent {
            bundle.includes = [ { } ];
            empty.includes = [ ];
          };
          expected = [ "bundle" ];
        };
        # An aspect with content can also hold aspects that have some.
        testNestedAspectsAreListed = {
          expr = aspectsWithContent {
            hardware.audio = {
              nixos = { };
              effects.homeManager = { };
            };
          };
          expected = [
            "hardware/audio"
            "hardware/audio/effects"
          ];
        };
        testStructuralKeysAreNotAspects = {
          expr = aspectsWithContent {
            valou.provides.hogwarts.nixos = { };
          };
          expected = [ ];
        };

        testIncludesNestUnderTheirAspect = {
          expr = aspectTree {
            nodes = [
              (node "hogwarts" [ (include [ "hardware" ] "audio") ])
              (node "hardware/audio" [ (include [ "hardware" "audio" ] "effects") ])
              (node "hardware/audio/effects" [ ])
            ];
            expand = _: true;
          };
          expected = ''
            hogwarts
              hardware/audio
                hardware/audio/effects
          '';
        };
        # A node `expand` rejects keeps its includes unread: den throws on some.
        testRejectedNodesAreNotRead = {
          expr = aspectTree {
            nodes = [
              (node "hogwarts" [ (include [ "den" "batteries" ] "hostname") ])
              (node "den/batteries/hostname" (throw "read"))
            ];
            expand = identity: identity == "hogwarts";
          };
          expected = ''
            hogwarts
              den/batteries/hostname
          '';
        };
        testRejectedRootsAreLeftOut = {
          expr = aspectTree {
            nodes = [
              (node "hogwarts" [ ])
              (node "default" [ ])
            ];
            expand = identity: identity == "hogwarts";
          };
          expected = "hogwarts\n";
        };
        testEmptyAnonymousRootsAreLeftOut = {
          expr = aspectTree {
            nodes = [
              (node "valou/hogwarts/<when>:0" [ ])
              (node "valou/hogwarts/<when>:1" [ (include null "valou/hogwarts/<anon>:0") ])
            ];
            expand = _: true;
          };
          expected = ''
            valou/hogwarts/<when>:1
              valou/hogwarts/<anon>:0
          '';
        };

        # droppedNixosContent: valou on hogwarts, over hand-built aspects.
        testUsersNixosIncludeIsDropped = {
          expr = dropped {
            valou.includes = [ (include [ "applications" "shells" ] "fish") ];
            hogwarts = { };
          };
          expected = [
            {
              host = "hogwarts";
              user = "valou";
              aspect = "applications.shells.fish";
            }
          ];
        };
        testHostIncludeKeepsIt = {
          expr = dropped {
            valou.includes = [ (include [ "applications" "shells" ] "fish") ];
            hogwarts.includes = [ (include [ ] "host-base") ];
            host-base.includes = [ (include [ "applications" "shells" ] "fish") ];
          };
          expected = [ ];
        };
        testProvidesHostKeepsIt = {
          expr = dropped {
            valou = {
              includes = [ (include [ "applications" "shells" ] "fish") ];
              provides.hogwarts.includes = [ (include [ "applications" "shells" ] "fish") ];
            };
            hogwarts = { };
          };
          expected = [ ];
        };
        testProvidesToHostsKeepsIt = {
          expr = dropped {
            valou = {
              includes = [ (include [ "applications" "shells" ] "fish") ];
              provides.to-hosts.includes = [ (include [ "applications" "shells" ] "fish") ];
            };
            hogwarts = { };
          };
          expected = [ ];
        };
        testHomeOnlyIncludeIsKept = {
          expr = dropped {
            valou.includes = [ (include [ "applications" "browsers" ] "zen-browser") ];
            applications.browsers.zen-browser.homeManager = { };
            hogwarts = { };
          };
          expected = [ ];
        };
        # The `nixos` side of an aspect a home-only include brings is dropped too.
        testNestedNixosIncludeIsDropped = {
          expr = dropped {
            valou.includes = [ (include [ "applications" "networking" ] "ssh") ];
            applications.networking.ssh = {
              homeManager = { };
              includes = [ (include [ ] "secrets") ];
            };
            secrets.nixos = { };
            hogwarts = { };
          };
          expected = [
            {
              host = "hogwarts";
              user = "valou";
              aspect = "secrets";
            }
          ];
        };
        testUsersOwnNixosIsDropped = {
          expr = dropped {
            valou.nixos = { };
            hogwarts = { };
          };
          expected = [
            {
              host = "hogwarts";
              user = "valou";
              aspect = "valou";
            }
          ];
        };
        # den's own aspects (batteries) aren't walked: den throws on some.
        testForeignAspectsAreNotWalked = {
          expr = droppedNixosContent {
            aspects = {
              valou.includes = [ (include [ "den" "batteries" ] "define-user") ];
              den.batteries.define-user = {
                nixos = { };
                includes = throw "read";
              };
              hogwarts = { };
            };
            hostUsers.hogwarts = [ "valou" ];
            isLocal = path: !(lib.hasPrefix "den." path);
          };
          expected = [ ];
        };
        # Against den itself, so the check can't pass by walking nothing.
        testRealUserReachesFish = {
          expr = lib.elem "applications.shells.fish" (
            reachedAspectPaths {
              aspects = den.aspects;
              isLocal = isLocalAspect;
            } [ "valou" ]
          );
          expected = true;
        };
      };
    in
    {
      checks.aspects-helpers =
        if failures == [ ] then
          pkgs.writeText "aspects-helpers-tests" "ok"
        else
          throw "aspects helper tests failed:\n${lib.generators.toPretty { } failures}";
    };
}
