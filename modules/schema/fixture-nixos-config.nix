# For fixture tests: the evaluated NixOS config of the den host `name`, a
# fixture that publishes no configuration (`intoAttr = [ ]`), e.g.
# `(fixtureNixosConfig "ssh-server-fixture").services.openssh.enable`. See
# "Testing an aspect's `nixos` content on a fixture host" in
# docs/den-gotchas.md.
{ config, lib, ... }:
{
  _module.args.fixtureNixosConfig =
    name:
    let
      matches = lib.concatMap (hosts: lib.optional (hosts ? ${name}) hosts.${name}) (
        lib.attrValues config.den.hosts
      );
      host =
        if matches == [ ] then
          throw "fixtureNixosConfig: no den host is named ${name}."
        else
          lib.head matches;
    in
    (host.instantiate {
      modules = [
        host.mainModule
        { nixpkgs.hostPlatform = host.system; }
      ];
    }).config;
}
