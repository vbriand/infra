# Tests for Syncthing's host side, run by `nix flake check`: the firewall
# ports of two fixture hosts that include it, one with a User who has
# Syncthing devices and one whose User has none.
#
# The fixtures are den hosts that publish no configuration (`intoAttr = [ ]`),
# so CI, the open ports check and compare-builds' builds don't see them.
{ config, den, ... }:
{
  # Set on the User, as a real User's devices are (docs/den-gotchas.md).
  den.users.fixture-syncing.settings.applications.networking.syncthing.devices.fixture-peer.id =
    "AAAAAAA-AAAAAAA-AAAAAAA-AAAAAAA-AAAAAAA-AAAAAAA-AAAAAAA-AAAAAAA";

  den.hosts.x86_64-linux.syncthing-fixture-syncing = {
    intoAttr = [ ];
    users.fixture-syncing = { };
  };
  den.hosts.x86_64-linux.syncthing-fixture-idle = {
    intoAttr = [ ];
    users.fixture-idle = { };
  };

  den.aspects =
    let
      fixtureHost = {
        includes = [ den.aspects.applications.networking.syncthing ];
        # No disk or boot loader to declare.
        nixos.boot.isContainer = true;
      };
    in
    {
      syncthing-fixture-syncing = fixtureHost;
      syncthing-fixture-idle = fixtureHost;
      fixture-syncing.includes = [ den.batteries.define-user ];
      fixture-idle.includes = [ den.batteries.define-user ];
    };

  perSystem =
    { lib, unitTestChecks, ... }:
    let
      nixosOf =
        name:
        let
          host = config.den.hosts.x86_64-linux.${name};
        in
        (host.instantiate {
          modules = [
            host.mainModule
            { nixpkgs.hostPlatform = host.system; }
          ];
        }).config;

      portsOf =
        name:
        let
          inherit ((nixosOf name).networking) firewall;
        in
        {
          tcp = firewall.allowedTCPPorts;
          udp = firewall.allowedUDPPorts;
        };

      tests = {
        testPortsOpenWhenAUserHasDevices = {
          expr = portsOf "syncthing-fixture-syncing";
          expected = {
            tcp = [ 22000 ];
            udp = [ 22000 ];
          };
        };
        # Nothing to sync with, so nothing to reach.
        testPortsClosedWhenNoUserHasDevices = {
          expr = portsOf "syncthing-fixture-idle";
          expected = {
            tcp = [ ];
            udp = [ ];
          };
        };
      };
    in
    {
      checks = unitTestChecks {
        subject = "syncthing";
        kind = "fixture";
        inherit tests;
      };
    };
}
