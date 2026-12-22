# For per-host checks: the evaluated NixOS hosts of `system`, by name, e.g.
# `lib.mapAttrs (_: nixos: nixos.config.fileSystems) (nixosHostsOn system)`.
{ inputs, lib, ... }:
{
  _module.args.nixosHostsOn =
    system:
    lib.filterAttrs (_: nixos: nixos.pkgs.stdenv.hostPlatform.system == system) (
      inputs.self.nixosConfigurations or { }
    );

  # A check that reads `nixosConfigurations` itself is defined for every
  # system and evaluates hosts built for another there. Allowed elsewhere:
  # dev.nix, whose mount points check spans every system and whose sops
  # manifests check filters by system, and vm.nix, which runs hogwarts.
  perSystem =
    { pkgs, ... }:
    {
      checks.hosts-read-through-nixos-hosts-on =
        pkgs.runCommand "hosts-read-through-nixos-hosts-on" { nativeBuildInputs = [ pkgs.gnugrep ]; }
          ''
            cd ${inputs.self}/modules
            if grep -rn --include='*.nix' 'self\.nixosConfigurations' . \
              | grep -v -e '^\./hosts/nixos-hosts-on\.nix:' -e '^\./dev\.nix:' -e '^\./vm\.nix:'; then
              echo "The files above read nixosConfigurations directly: read the hosts" >&2
              echo "through nixosHostsOn (modules/hosts/nixos-hosts-on.nix) instead." >&2
              exit 1
            fi
            touch $out
          '';
    };
}
