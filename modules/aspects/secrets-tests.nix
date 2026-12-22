# Tests for `secrets.passwords`, run by `nix flake check`: the config of a
# fixture host that includes it.
#
# The fixture is a den host that publishes no configuration (`intoAttr = [ ]`),
# so CI, the sops-manifests check and compare-builds' builds don't see it; it
# does show in the `entities` output. No `passwords/fixture-*` key exists in
# nix-secrets, which only the manifest build would notice.
{ config, den, ... }:
{
  den.hosts.x86_64-linux.passwords-fixture = {
    intoAttr = [ ];
    users.fixture-alice = { };
    users.fixture-bob = { };
  };

  den.aspects.passwords-fixture = {
    includes = [ den.aspects.secrets.passwords ];
    # No disk or boot loader to declare.
    nixos.boot.isContainer = true;
  };
  den.aspects.fixture-alice.includes = [ den.batteries.define-user ];
  den.aspects.fixture-bob.includes = [ den.batteries.define-user ];

  perSystem =
    { lib, unitTestChecks, ... }:
    let
      host = config.den.hosts.x86_64-linux.passwords-fixture;
      nixos =
        (host.instantiate {
          modules = [
            host.mainModule
            { nixpkgs.hostPlatform = host.system; }
          ];
        }).config;

      fixtureUsers = { inherit (nixos.users.users) fixture-alice fixture-bob; };

      fixtureTests = {
        # Login passwords have their own file, which every host that includes
        # `secrets.passwords` can decrypt (docs/adr/0003).
        testPasswordsReadFromPasswordsFile = {
          expr = lib.mapAttrs (_: secret: baseNameOf secret.sopsFile) nixos.sops.secrets;
          expected = {
            "passwords/fixture-alice" = "passwords.yaml";
            "passwords/fixture-bob" = "passwords.yaml";
          };
        };
        # Decrypted before users are created, so each User on the host logs in
        # with their own.
        testEachUserLogsInWithTheirOwnPassword = {
          expr = lib.mapAttrs (_: user: user.hashedPasswordFile) fixtureUsers;
          expected = {
            fixture-alice = "/run/secrets-for-users/passwords/fixture-alice";
            fixture-bob = "/run/secrets-for-users/passwords/fixture-bob";
          };
        };
        testFixtureHostEvaluates = {
          expr = lib.hasSuffix ".drv" nixos.system.build.toplevel.drvPath;
          expected = true;
        };
      };
    in
    {
      checks = unitTestChecks {
        subject = "secrets-passwords";
        kind = "fixture";
        tests = fixtureTests;
      };
    };
}
