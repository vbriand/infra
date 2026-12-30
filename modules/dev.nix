# Developer tooling for this repo:
#   nix develop                          shell with commitlint, gh, jq, nix-diff, nixfmt, lefthook
#   nix fmt                              format every .nix file
#   nix flake check                      formatting, workflow lint, no executable file, shared
#                                        aspects naming no user, host or host mount point,
#                                        + evaluation of every host and home, + every sops
#                                        manifest and value checked against the pinned secrets,
#                                        + every declared Steam plugin built and enabled
#   nix run .#compare-builds -- <ref>    compare every host and home build, and the entities,
#                                        against a git ref
#   nix run .#compare-builds -- --each <base>
#                                        compare each commit in <base>..HEAD against its parent
#   nix eval --json .#entities.<host>    what den resolved for a host and its users (settings,
#                                        identity, displays)
#   nix run .#commitlint -- --from <ref> lint commit messages (the commit-msg hook and CI run it)
#   nix run .#lock-changes <old> <new>   list the inputs that differ between two flake.locks
#   nix run .#lock-secrets               Lock update of nix-secrets, with the SSH key loaded from sops
#   nix run .#fetch-uncached-sources     download every source the binary cache can't provide
#                                        (CI's `sources` workflow, with an empty store)
{
  config,
  inputs,
  lib,
  ...
}:
let
  # Every declared host and user name, plus those named by standalone homes
  # (`user@host`). Shared aspects must name none of them (docs/adr/0001). A
  # test fixture host publishes no configuration (`intoAttr = [ ]`), so it
  # and its users are left out: they are named only in their test.
  hosts = lib.filter (host: host.intoAttr != [ ]) (
    lib.concatMap lib.attrValues (lib.attrValues config.den.hosts)
  );
  entityNames = lib.unique (
    map (host: host.name) hosts
    ++ lib.concatMap (host: lib.attrNames host.users) hosts
    ++ lib.concatMap (home: lib.splitString "@" home) (
      lib.concatMap lib.attrNames (lib.attrValues config.den.homes)
    )
  );

  # Every host's own mount points, leaving out the standard ones every NixOS
  # host has. A shared aspect that names one hard-codes that host's disk layout
  # (docs/adr/0001).
  standardMounts = [
    "/"
    "/boot"
    "/home"
    "/nix"
  ];
  hostMounts = lib.unique (
    lib.filter (mount: !(lib.elem mount standardMounts) && !(lib.hasPrefix "/var/" mount)) (
      lib.concatMap (nixos: lib.attrNames nixos.config.fileSystems) (
        lib.attrValues (inputs.self.nixosConfigurations or { })
      )
    )
  );
in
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
      nixosConfigs = lib.filterAttrs (_: nixos: nixos.pkgs.stdenv.hostPlatform.system == system) (
        inputs.self.nixosConfigurations or { }
      );
      # A home built inside a host (ADR 0002) isn't in homeConfigurations,
      # only in its host's home-manager.users, named here `<user>@<host>`.
      hostHomes = lib.concatMapAttrs (
        hostName: nixos:
        lib.mapAttrs' (userName: homeConfig: lib.nameValuePair "${userName}@${hostName}" homeConfig) (
          nixos.config.home-manager.users or { }
        )
      ) nixosConfigs;
      homeConfigs = lib.mapAttrs (_: home: home.config) homes // hostHomes;
    in
    {
      formatter = pkgs.nixfmt-tree;

      checks = {
        format = pkgs.runCommand "nixfmt-check" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
          find ${inputs.self} -name '*.nix' -print0 | xargs -0 nixfmt --check
          touch $out
        '';

        # Every script runs through Nix, so an executable bit is a copy's leftover
        # (a facter.json carried over on a USB stick, #114).
        no-executable-files = pkgs.runCommand "no-executable-files" { } ''
          found="$(find ${inputs.self} -type f -perm /111 -printf '%P\n')"
          if [ -n "$found" ]; then
            echo "Executable files; clear the bit with chmod -x:" >&2
            echo "$found" >&2
            exit 1
          fi
          touch $out
        '';

        # A broken workflow otherwise only shows when GitHub runs it, which for a
        # scheduled one can be days after the merge.
        actionlint = pkgs.runCommand "actionlint-check" { nativeBuildInputs = [ pkgs.actionlint ]; } ''
          actionlint ${inputs.self}/.github/workflows/*.yml
          touch $out
        '';

        # A user's or host's data lives on its den entity, never in a shared
        # aspect (docs/adr/0001-personal-data-lives-on-entities.md).
        shared-aspects-name-no-entity =
          pkgs.runCommand "shared-aspects-name-no-entity" { nativeBuildInputs = [ pkgs.gnugrep ]; }
            ''
              cd ${inputs.self}/modules/aspects
              if grep -rnwF ${
                lib.concatMapStringsSep " " (name: "-e ${lib.escapeShellArg name}") entityNames
              } .; then
                echo "Shared aspects name a user or host (above). Move the value onto that" >&2
                echo "entity's identity or settings: docs/adr/0001-personal-data-lives-on-entities.md" >&2
                exit 1
              fi
              touch $out
            '';

        # A host's disk layout lives on its den entity too: a shared aspect reads a
        # path from a host setting instead of naming the host's mount point.
        shared-aspects-name-no-host-mount =
          pkgs.runCommand "shared-aspects-name-no-host-mount" { nativeBuildInputs = [ pkgs.gnugrep ]; }
            ''
              cd ${inputs.self}/modules/aspects
              ${lib.optionalString (hostMounts != [ ]) ''
                if grep -rnF ${
                  lib.concatMapStringsSep " " (mount: "-e ${lib.escapeShellArg mount}") hostMounts
                } .; then
                  echo "Shared aspects name a host's mount point (above). Read the path from a" >&2
                  echo "host setting: docs/adr/0001-personal-data-lives-on-entities.md" >&2
                  exit 1
                fi
              ''}
              touch $out
            '';

        # Evaluating each home's derivation path is enough to catch evaluation errors
        # without building anything. home-manager prints its `warnings` (a
        # deprecated default, say) with a plain trace that abort-on-warn lets
        # through, so a home with any fails here.
        homes = pkgs.writeText "homes-evaluate" (
          builtins.toJSON (
            lib.mapAttrs (
              name: home:
              let
                inherit (home.config) warnings;
              in
              if warnings != [ ] then
                throw "home ${name} has warnings:\n${lib.concatMapStringsSep "\n" (w: "- ${w}") warnings}"
              else
                builtins.unsafeDiscardStringContext home.activationPackage.drvPath
            ) homes
          )
        );

        # sops-nix checks that every declared secret's key exists in the pinned
        # secrets file only when it builds a manifest, and evaluation doesn't
        # build. One missing key fails the whole manifest at activation, so a
        # host or home would lose every secret, not just the new one.
        sops-manifests =
          let
            hostManifests = lib.concatMap (nixos: [
              nixos.config.system.build.sops-nix-manifest
              nixos.config.system.build.sops-nix-users-manifest
            ]) (lib.attrValues nixosConfigs);
            # The home manifest is only reachable through the script that installs it.
            # A home with no secret has neither, as sops-nix then installs nothing.
            homeScripts = lib.mapAttrs (
              _: homeConfig: lib.head homeConfig.systemd.user.services.sops-nix.Service.ExecStart
            ) (lib.filterAttrs (_: homeConfig: (homeConfig.sops.secrets or { }) != { }) homeConfigs);
          in
          pkgs.runCommand "sops-manifests" { nativeBuildInputs = [ pkgs.gnugrep ]; } ''
            # Naming each manifest here is what makes Nix build it.
            : ${lib.concatStringsSep " " hostManifests}
            ${lib.concatStrings (
              lib.mapAttrsToList (name: script: ''
                if ! grep -qE '/nix/store/[a-z0-9]{32}-manifest\.json' ${script}; then
                  echo "${name}: the sops-nix user service no longer runs a manifest from its" >&2
                  echo "ExecStart, so its secrets go unchecked: update sops-manifests." >&2
                  exit 1
                fi
              '') homeScripts
            )}
            touch $out
          '';

        # Millennium matches its enabled list on the `name` in a Steam plugin's
        # plugin.json, and leaves any other plugin off without an error. It loads the
        # plugin from its built script. The `homes` check only evaluates, so building
        # every declared plugin here also catches one a Lock update breaks.
        steam-plugins =
          let
            pluginsOf =
              homeConfig:
              let
                folder = "${lib.removePrefix "${homeConfig.home.homeDirectory}/" homeConfig.xdg.dataHome}/millennium/plugins/";
              in
              map
                (file: {
                  name = lib.removePrefix folder file.target;
                  path = file.source;
                })
                (
                  lib.filter (file: file.enable && lib.hasPrefix folder file.target) (
                    lib.attrValues homeConfig.home.file
                  )
                );
            steamHomes = lib.filterAttrs (
              _: homeConfig: pluginsOf homeConfig != [ ] || homeConfig.xdg.configFile ? "millennium/config.json"
            ) homeConfigs;
          in
          pkgs.runCommand "steam-plugins" { nativeBuildInputs = [ pkgs.jq ]; } ''
            failed=
            fail() {
              echo "$1" >&2
              failed=1
            }

            # check_home <home> <folder of its plugins> <Millennium's config file>
            check_home() {
              : > names
              for plugin in "$2"/*; do
                [ -e "$plugin" ] || continue
                folder="$(basename "$plugin")"
                if [ ! -f "$plugin/plugin.json" ]; then
                  fail "$1: Steam plugin $folder has no plugin.json"
                  continue
                fi
                name="$(jq -r .name "$plugin/plugin.json")"
                echo "$name" >> names
                if [ "$folder" != "$name" ]; then
                  fail "$1: Steam plugin folder $folder differs from the name in its plugin.json, $name"
                fi
                if [ ! -s "$plugin/.millennium/Dist/index.js" ]; then
                  fail "$1: Steam plugin $folder has no built script (.millennium/Dist/index.js)"
                fi
                # What Millennium's compiler leaves of a file it was told to embed
                # but didn't find: the script then crashes when Steam starts.
                if grep -qF '[].content' "$plugin"/.millennium/Dist/*.js; then
                  fail "$1: Steam plugin $folder was built without a file it embeds, such as its CSS"
                fi
              done
              sort -o names names
              jq -r '.plugins.enabledPlugins // [] | .[]' "$3" | sort > enabled
              while read -r name; do
                fail "$1: the enabled list has $name, which is no declared Steam plugin's plugin.json name"
              done < <(comm -13 names enabled)
              while read -r name; do
                fail "$1: Steam plugin $name isn't in the enabled list"
              done < <(comm -23 names enabled)
            }

            ${lib.concatStrings (
              lib.mapAttrsToList (name: homeConfig: ''
                check_home ${lib.escapeShellArg name} \
                  ${pkgs.linkFarm "steam-plugins-folder" (pluginsOf homeConfig)} \
                  ${homeConfig.xdg.configFile."millennium/config.json".source}
              '') steamHomes
            )}
            [ -z "$failed" ] || exit 1
            touch $out
          '';

        # sops-nix rejects a secret whose value isn't a string only when it installs
        # it, and the manifest check can't see values. Each encrypted value carries
        # its type in plain text, so any type but a string (or a comment) fails here.
        sops-string-values =
          pkgs.runCommand "sops-string-values" { nativeBuildInputs = [ pkgs.gnugrep ]; }
            ''
              if grep -nE 'ENC\[[^]]*,type:[a-z]+\]' ${inputs.nix-secrets}/secrets.yaml \
                | grep -vE ',type:(str|comment)\]'; then
                echo "The pinned nix-secrets store a value above as a non-string, which" >&2
                echo "sops-nix rejects at install time: re-store it as a string." >&2
                exit 1
              fi
              touch $out
            '';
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
          coreutils
          diffutils
          findutils
          gawk
          git
          gnugrep
          gnused
          jq
          nix-diff
        ];
        runtimeEnv.PACKAGE_ORDER_JQ = ./dev/package-order.jq;
        text = builtins.readFile ./dev/compare-builds.sh;
      };

      # compare-builds' package-order filter: each folder in package-order-tests/
      # holds the before.json and after.json (`nix derivation show` output) of
      # two builds' differing derivations, and the expected.json it prints.
      checks.package-order =
        let
          cases = lib.attrNames (
            lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./dev/package-order-tests)
          );
        in
        pkgs.runCommand "package-order-tests"
          {
            nativeBuildInputs = [
              pkgs.diffutils
              pkgs.jq
            ];
          }
          ''
            ${lib.concatMapStrings (case: ''
              echo "package-order: ${case}"
              jq -S -n \
                --slurpfile before ${./dev/package-order-tests}/${case}/before.json \
                --slurpfile after ${./dev/package-order-tests}/${case}/after.json \
                -f ${./dev/package-order.jq} > actual.json
              diff -u ${./dev/package-order-tests}/${case}/expected.json actual.json
            '') cases}
            touch $out
          '';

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
      packages.lock-secrets = pkgs.writeShellApplication {
        name = "lock-secrets";
        runtimeInputs = with pkgs; [
          git
          jq
          openssh
          sops
        ];
        text = builtins.readFile ./dev/lock-secrets.sh;
      };

      packages.check-staged = pkgs.writeShellApplication {
        name = "check-staged";
        runtimeInputs = [ pkgs.git ];
        text = builtins.readFile ./dev/check-staged.sh;
      };
    };
}
