# Unit tests for the helpers in aspects.nix, run by `nix flake check`.
{ aspectsWithContent, aspectTree, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      node = identity: includes: { inherit identity includes; };
      include = chain: name: {
        inherit name;
        meta.aspect-chain = chain;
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
