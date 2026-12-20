# Tests for the SSH server aspect, run by `nix flake check`: accept/reject
# tests for its authorized keys setting, and the config of a fixture host that
# includes it.
#
# The fixture is a den host that publishes no configuration (`intoAttr = [ ]`),
# so CI, the open ports check and compare-builds' builds don't see it; it does
# show in the `entities` output. Until a real host includes the server, it is
# also what reaches the aspect for the `unreached-aspects` check.
{
  config,
  den,
  settingsRejected,
  ...
}:
let
  # A made-up key: its base64 is valid, but no one holds its private half.
  key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl fixture@laptop";
in
{
  # Set on the User, as a real User's keys are (docs/adr/0001).
  den.users.fixture-keyed.settings.applications.networking.ssh.server.authorizedKeys = [ key ];

  den.hosts.x86_64-linux.ssh-server-fixture = {
    intoAttr = [ ];
    users.fixture-keyed = { };
    users.fixture-keyless = { };
  };

  den.aspects.ssh-server-fixture = {
    includes = [ den.aspects.applications.networking.ssh.server ];
    # No disk or boot loader to declare.
    nixos.boot.isContainer = true;
  };
  den.aspects.fixture-keyed.includes = [ den.batteries.define-user ];
  den.aspects.fixture-keyless.includes = [ den.batteries.define-user ];

  perSystem =
    { lib, unitTestChecks, ... }:
    let
      accepts =
        authorizedKeys:
        !(settingsRejected { inherit (den.aspects) applications; } {
          applications.networking.ssh.server = { inherit authorizedKeys; };
        });

      host = config.den.hosts.x86_64-linux.ssh-server-fixture;
      nixos =
        (host.instantiate {
          modules = [
            host.mainModule
            { nixpkgs.hostPlatform = host.system; }
          ];
        }).config;

      settingsTests = {
        testAuthorizedKeysAcceptsNone = {
          expr = accepts [ ];
          expected = true;
        };
        testAuthorizedKeysAcceptsPublicKeys = {
          expr = accepts [
            key
            "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl"
            "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQC7 rsa@laptop"
            "ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTY= ecdsa@laptop"
            "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29t key@yubikey"
          ];
          expected = true;
        };
        # A sops key name, as `keySecret` takes, is not a key.
        testAuthorizedKeysRejectsSecretName = {
          expr = accepts [ "keys/ssh/fixture-keyed" ];
          expected = false;
        };
        testAuthorizedKeysRejectsPrivateKey = {
          expr = accepts [ "-----BEGIN OPENSSH PRIVATE KEY-----\nb3BlbnNzaC1rZXktdjEAAAAA\n" ];
          expected = false;
        };
        testAuthorizedKeysRejectsTwoKeysInOne = {
          expr = accepts [ "${key}\n${key}" ];
          expected = false;
        };
      };

      fixtureTests = {
        # Only the ed25519 key `secrets` declares, not NixOS' RSA one beside it.
        testHostKeyIsSecretsEd25519Only = {
          expr = nixos.services.openssh.hostKeys;
          expected = [
            {
              path = "/etc/ssh/ssh_host_ed25519_key";
              type = "ed25519";
            }
          ];
        };
        testPort22IsOpenOnEveryInterface = {
          expr = {
            inherit (nixos.networking.firewall) enable allowedTCPPorts;
            interfaces = lib.attrNames nixos.networking.firewall.interfaces;
          };
          expected = {
            enable = true;
            allowedTCPPorts = [ 22 ];
            interfaces = [ ];
          };
        };
        testOnlyKeysLogIn = {
          expr = {
            inherit (nixos.services.openssh) enable authorizedKeysInHomedir;
            inherit (nixos.services.openssh.settings)
              PasswordAuthentication
              KbdInteractiveAuthentication
              ;
          };
          expected = {
            enable = true;
            # Only the User's own setting authorizes a key, never a file in their home.
            authorizedKeysInHomedir = false;
            PasswordAuthentication = false;
            KbdInteractiveAuthentication = false;
          };
        };
        testEachUserGetsTheirOwnKeys = {
          expr = lib.mapAttrs (_: user: user.openssh.authorizedKeys.keys) {
            inherit (nixos.users.users) fixture-keyed fixture-keyless;
          };
          expected = {
            fixture-keyed = [ key ];
            fixture-keyless = [ ];
          };
        };
        testFixtureHostEvaluates = {
          expr = lib.hasSuffix ".drv" nixos.system.build.toplevel.drvPath;
          expected = true;
        };
      };
    in
    {
      checks =
        unitTestChecks {
          subject = "ssh-server";
          kind = "settings";
          tests = settingsTests;
        }
        // unitTestChecks {
          subject = "ssh-server";
          kind = "fixture";
          tests = fixtureTests;
        };
    };
}
