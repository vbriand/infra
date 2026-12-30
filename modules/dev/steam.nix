# Checks on what the homes give Steam, which only fails once Steam runs. See
# docs/steam-gotchas.md for debugging it there.
{
  perSystem =
    {
      homeConfigs,
      lib,
      pkgs,
      secretsSteamCannotRead,
      ...
    }:
    {
      # The sops secrets and templates a home links into a folder that Steam or
      # Millennium reads. sops-nix makes a link to where it decrypts them, which
      # Steam's container doesn't show, so the file is missing there.
      _module.args.secretsSteamCannotRead =
        homeConfig:
        let
          steamFolders = [
            "${homeConfig.home.homeDirectory}/.steam/"
            "${homeConfig.xdg.dataHome}/Steam/"
            "${homeConfig.xdg.dataHome}/millennium/"
            "${homeConfig.xdg.configHome}/millennium/"
          ];
          linkedIn =
            kind: files:
            lib.mapAttrsToList (name: _: "${kind} ${name}") (
              lib.filterAttrs (_: file: lib.any (folder: lib.hasPrefix folder file.path) steamFolders) files
            );
        in
        # A home without the `secrets` aspect has no `sops` option.
        linkedIn "secret" (homeConfig.sops.secrets or { })
        ++ linkedIn "template" (homeConfig.sops.templates or { });

      checks = {
        secrets-steam-can-read =
          let
            problems = lib.filterAttrs (_: names: names != [ ]) (
              lib.mapAttrs (_: secretsSteamCannotRead) homeConfigs
            );
          in
          if problems == { } then
            pkgs.writeText "secrets-steam-can-read" "ok"
          else
            throw ''
              Steam can't read these files, because its container doesn't show the folder sops-nix links them to:
              ${lib.concatStringsSep "\n" (
                lib.mapAttrsToList (home: names: "- ${home}: ${lib.concatStringsSep ", " names}") problems
              )}
              Leave out their `path`, and copy them into place from a user service, as `steam-easygrid-config` does (docs/steam-gotchas.md).'';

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
      };
    };
}
