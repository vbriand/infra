# Developer tooling for this repo:
#   nix develop                          shell with commitlint, gh, jq, nix-diff, nixfmt, lefthook
#   nix fmt                              format every .nix file
#   nix flake check                      formatting, workflow lint + evaluation of every host and home
#   nix run .#compare-builds -- <ref>    compare every host and home build against a git ref
#   nix run .#commitlint -- --from <ref> lint commit messages (the commit-msg hook and CI run it)
#   nix run .#lock-changes <old> <new>   list the inputs that differ between two flake.locks
{ inputs, ... }:
{
  perSystem =
    {
      pkgs,
      lib,
      system,
      self',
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

        # A broken workflow otherwise only shows when GitHub runs it, which for a
        # scheduled one can be days after the merge.
        actionlint = pkgs.runCommand "actionlint-check" { nativeBuildInputs = [ pkgs.actionlint ]; } ''
          actionlint ${inputs.self}/.github/workflows/*.yml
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
          self'.packages.commitlint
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

      # Conventional Commits with 72-character lines, which GitHub shows unwrapped.
      # The config lives in the store: commitlint can't resolve its bundled
      # config-conventional by name from a config file in the repo.
      packages.commitlint =
        let
          conventional = "${pkgs.commitlint}/lib/node_modules/@commitlint/root/@commitlint/config-conventional/lib/index.js";
          config = pkgs.writeText "commitlint.config.mjs" ''
            export default {
              extends: ["${conventional}"],
              rules: {
                "header-max-length": [2, "always", 72],
                "body-max-line-length": [2, "always", 72],
                "footer-max-line-length": [2, "always", 72],
                "scope-case": [2, "always", "kebab-case"],
              },
            };
          '';
        in
        pkgs.writeShellApplication {
          name = "commitlint";
          runtimeInputs = [ pkgs.git ];
          text = ''
            exec ${lib.getExe pkgs.commitlint} --config ${config} "$@"
          '';
        };

      # Used by the lefthook pre-commit hook.
      packages.check-staged = pkgs.writeShellApplication {
        name = "check-staged";
        runtimeInputs = [ pkgs.git ];
        text = builtins.readFile ./dev/check-staged.sh;
      };
    };
}
