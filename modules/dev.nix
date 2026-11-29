# Developer tooling for this repo:
#   nix develop                          shell with gh, jq, nix-diff, nixfmt, lefthook
#   nix fmt                              format every .nix file
#   nix flake check                      formatting + evaluation of every host and home
#   nix run .#compare-builds -- <ref>    compare every host and home build against a git ref
{ inputs, ... }:
{
  perSystem =
    {
      pkgs,
      lib,
      system,
      ...
    }:
    let
      # Standalone homes aren't checked by `nix flake check` itself; nixosConfigurations are.
      homes = lib.filterAttrs (_: home: home.pkgs.stdenv.hostPlatform.system == system) (
        inputs.self.homeConfigurations or { }
      );
    in
    {
      formatter = pkgs.nixfmt-tree;

      checks = {
        format = pkgs.runCommand "nixfmt-check" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
          find ${inputs.self} -name '*.nix' -print0 | xargs -0 nixfmt --check
          touch $out
        '';

        # Evaluating each home's derivation path is enough to catch evaluation errors
        # without building anything.
        homes = pkgs.writeText "homes-evaluate" (
          builtins.toJSON (
            lib.mapAttrs (_: home: builtins.unsafeDiscardStringContext home.activationPackage.drvPath) homes
          )
        );
      };

      devShells.default = pkgs.mkShell {
        packages = with pkgs; [
          gh
          jq
          lefthook
          nix-diff
          nixfmt
        ];
        # Reinstalling keeps the store path baked into .git/hooks current.
        shellHook = ''
          lefthook install >/dev/null
        '';
      };

      packages.compare-builds = pkgs.writeShellApplication {
        name = "compare-builds";
        runtimeInputs = with pkgs; [
          git
          jq
          nix-diff
        ];
        text = builtins.readFile ./dev/compare-builds.sh;
      };

      # Used by the lefthook pre-commit hook.
      packages.check-staged = pkgs.writeShellApplication {
        name = "check-staged";
        runtimeInputs = [ pkgs.git ];
        text = builtins.readFile ./dev/check-staged.sh;
      };
    };
}
