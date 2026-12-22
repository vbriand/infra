# Unit tests for `fixtureNixosConfig`, run by `nix flake check`, against a
# den host of its own: it reads den's data (CODING_STANDARDS.md).
{ fixtureNixosConfig, ... }:
{
  den.hosts.x86_64-linux.fixture-nixos-config-fixture.intoAttr = [ ];
  # No disk or boot loader to declare.
  den.aspects.fixture-nixos-config-fixture.nixos.boot.isContainer = true;

  perSystem =
    { lib, unitTestChecks, ... }:
    let
      tests = {
        # den.batteries.hostname, in every host's defaults, names it.
        testBuildsTheNamedHost = {
          expr = (fixtureNixosConfig "fixture-nixos-config-fixture").networking.hostName;
          expected = "fixture-nixos-config-fixture";
        };
        testUnknownHostFails = {
          expr = (builtins.tryEval (fixtureNixosConfig "no-such-host").networking.hostName).success;
          expected = false;
        };
      };
    in
    {
      checks = unitTestChecks {
        subject = "fixture-nixos-config";
        kind = "helpers";
        inherit tests;
      };
    };
}
