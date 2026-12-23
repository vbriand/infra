# Tests for the nh aspect, run by `nix flake check`: accept/reject tests for
# its settings, and the config of fixture hosts that include it, for the
# signing between a host and the one it Upgrades (ADR 0002).
#
# The fixtures are den hosts that publish no configuration (`intoAttr = [ ]`),
# so CI, the open ports check and compare-builds' builds don't see them; see
# server-tests.nix.
{
  den,
  fixtureNixosConfig,
  lib,
  settingsRejected,
  ...
}:
let
  # A made-up key: its base64 is valid, but no one holds its private half.
  publicKey = "nh-builder-fixture-1:TBFOPRV94MqEYKvuVOOPDtUW5EY63N8z7cRgZDV+UK0=";

  fixtures = {
    # Signs what it builds.
    nh-builder-fixture.signingKey = {
      inherit publicKey;
      secret = "keys/nix-signing/nh-builder-fixture";
    };
    # Upgraded from the builder.
    nh-receiver-fixture.upgradedFrom = "nh-builder-fixture";
    # Neither signs nor is Upgraded from another host.
    nh-plain-fixture = { };
    # Upgraded from hosts it can't trust.
    nh-unknown-upgrader-fixture.upgradedFrom = "no-such-host";
    nh-unsigned-upgrader-fixture.upgradedFrom = "nh-plain-fixture";
  };
in
{
  den.hosts.x86_64-linux = lib.mapAttrs (_: nh: {
    intoAttr = [ ];
    settings = { inherit nh; };
  }) fixtures;

  den.aspects = lib.mapAttrs (_: _: {
    includes = [ den.aspects.nh ];
    # No disk or boot loader to declare.
    nixos.boot.isContainer = true;
  }) fixtures;

  perSystem =
    {
      unitTestChecks,
      ...
    }:
    let
      accepts = nh: !(settingsRejected { inherit (den.aspects) nh; } { inherit nh; });
      acceptsCheckout = checkout: accepts { inherit checkout; };
      acceptsSigningKey = signingKey: accepts { inherit signingKey; };

      nixSettings = name: (fixtureNixosConfig name).nix.settings;
      throws = value: !(builtins.tryEval (builtins.deepSeq value null)).success;
      cacheKey = "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=";

      settingsTests = {
        testCheckoutAcceptsPathInHome = {
          expr = acceptsCheckout "Projects/infra";
          expected = true;
        };
        testCheckoutRejectsAbsolutePath = {
          expr = acceptsCheckout "/srv/infra";
          expected = false;
        };
        testCheckoutRejectsPathLeavingHome = {
          expr = acceptsCheckout "../srv/infra";
          expected = false;
        };
        testCheckoutRejectsTildePath = {
          expr = acceptsCheckout "~/Projects/infra";
          expected = false;
        };
        testSigningKeyAcceptsPublicKeyAndSecretName = {
          expr = acceptsSigningKey {
            inherit publicKey;
            secret = "keys/nix-signing/nh-builder-fixture";
          };
          expected = true;
        };
        # The private half is 64 bytes, not 32: never set as is.
        testSigningKeyRejectsPrivateKey = {
          expr = acceptsSigningKey {
            publicKey = "nh-builder-fixture-1:${lib.concatStrings (lib.replicate 86 "A")}==";
            secret = "keys/nix-signing/nh-builder-fixture";
          };
          expected = false;
        };
        testSigningKeyRejectsKeyWithoutName = {
          expr = acceptsSigningKey {
            publicKey = "TBFOPRV94MqEYKvuVOOPDtUW5EY63N8z7cRgZDV+UK0=";
            secret = "keys/nix-signing/nh-builder-fixture";
          };
          expected = false;
        };
        # A sops key name, not the key itself.
        testSigningKeyRejectsKeyAsSecret = {
          expr = acceptsSigningKey {
            inherit publicKey;
            secret = publicKey;
          };
          expected = false;
        };
        testUpgradedFromAcceptsHostName = {
          expr = accepts { upgradedFrom = "nh-builder-fixture"; };
          expected = true;
        };
        testUpgradedFromRejectsSshTarget = {
          expr = accepts { upgradedFrom = "user@nh-builder-fixture"; };
          expected = false;
        };
      };

      fixtureTests = {
        testBuilderSignsWithItsSecret = {
          expr = (nixSettings "nh-builder-fixture").secret-key-files;
          expected = [ "/run/secrets/keys/nix-signing/nh-builder-fixture" ];
        };
        testBuilderTrustsNoExtraKey = {
          expr = (nixSettings "nh-builder-fixture").trusted-public-keys;
          expected = [ cacheKey ];
        };
        testReceiverTrustsBuilderBesideCache = {
          expr = (nixSettings "nh-receiver-fixture").trusted-public-keys;
          expected = [
            cacheKey
            publicKey
          ];
        };
        testReceiverSignsNothing = {
          expr = (nixSettings "nh-receiver-fixture").secret-key-files or [ ];
          expected = [ ];
        };
        testPlainHostSignsAndTrustsNothingExtra = {
          expr = {
            inherit (nixSettings "nh-plain-fixture") trusted-public-keys;
            secret-key-files = (nixSettings "nh-plain-fixture").secret-key-files or [ ];
          };
          expected = {
            trusted-public-keys = [ cacheKey ];
            secret-key-files = [ ];
          };
        };
        testUnknownUpgraderThrows = {
          expr = throws (nixSettings "nh-unknown-upgrader-fixture").trusted-public-keys;
          expected = true;
        };
        testUnsignedUpgraderThrows = {
          expr = throws (nixSettings "nh-unsigned-upgrader-fixture").trusted-public-keys;
          expected = true;
        };
        testReceiverEvaluates = {
          expr = lib.hasSuffix ".drv" (fixtureNixosConfig "nh-receiver-fixture")
          .system.build.toplevel.drvPath;
          expected = true;
        };
      };
    in
    {
      checks =
        unitTestChecks {
          subject = "nh";
          kind = "settings";
          tests = settingsTests;
        }
        // unitTestChecks {
          subject = "nh";
          kind = "fixture";
          tests = fixtureTests;
        };
    };
}
