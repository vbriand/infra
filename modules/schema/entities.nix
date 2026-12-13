# What den resolved for each host and its users, as a flake output, so the
# facts aspects read can be inspected without probing an aspect:
#   nix eval --json .#entities.hogwarts.users.valou.settings
#   nix eval --raw .#entities.hogwarts.aspectTree
{
  hostTree,
  config,
  lib,
  ...
}:
let
  hosts = lib.foldl' (all: system: all // system) { } (lib.attrValues config.den.hosts);
in
{
  flake.entities = lib.mapAttrs (_: host: {
    inherit (host) displays settings;
    aspectTree = hostTree host;
    users = lib.mapAttrs (_: user: { inherit (user) identity settings; }) host.users;
  }) hosts;
}
