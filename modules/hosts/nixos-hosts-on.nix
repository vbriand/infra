# For per-host checks: the evaluated NixOS hosts of `system`, by name, e.g.
# `lib.mapAttrs (_: nixos: nixos.config.fileSystems) (nixosHostsOn system)`.
{ inputs, lib, ... }:
{
  _module.args.nixosHostsOn =
    system:
    lib.filterAttrs (_: nixos: nixos.pkgs.stdenv.hostPlatform.system == system) (
      inputs.self.nixosConfigurations or { }
    );
}
