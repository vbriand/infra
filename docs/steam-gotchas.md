# Steam gotchas

How Steam and Millennium fail on a host that builds fine, and where that shows. Found on hogwarts in #155, with Millennium 3.8.0.

## Steam's container hides the decrypted secrets

Steam and its Steam plugins run in a container that shows only part of `/run/user/<uid>`: `secrets.d`, where sops-nix decrypts to, isn't there. A sops `path` in a folder Steam reads is a link to it, so the file exists on the host and is missing for Steam ("No such file or directory"). Leave out `path` and copy the file from a user service that `sops-nix.service` wants, as `steam-easygrid-config` does in `modules/aspects/applications/gaming/millennium.nix`. The `secrets-steam-can-read` check fails on such a `path`. `/nix/store` is visible, so home-manager's links work.

To see a file as a Steam plugin does, look through its backend's process:

```sh
pid=$(pgrep -f '^[^ ]*luavm[^ ]* [^ ]*-<plugin>.sock')
ls -lL "/proc/$pid/root/<absolute path>"
```

## Where a Steam plugin's errors show

The logs hold megabytes and lines of thousands of characters. Filter on the time of the last start, and `cut` the lines. Older starts are in the `.previous.txt` beside each of Steam's logs.

| Looking for | File |
|---|---|
| A script that crashes | `~/.local/share/Steam/logs/webhelper_js.txt`, lines with `SteamUI: ERROR`. They don't name the plugin: search its script for the property in the error |
| A plugin's patches to Steam's own code | `~/.local/share/Steam/logs/console-linux.txt`, lines with `PATCHER` |
| A plugin's backend | `~/.local/state/millennium/logs/<plugin>_log.log`. A backend that only logs errors leaves an old file |

- `find pattern had no match` is normal: every patch is tried on every file. A patch works when some file has a `matched [` line for it, and the file it changed a `served patched` line.
- A backend that logs its start and then nothing, when it used to log more, points at a crash in the plugin's script.

## A plugin that built can still be broken

Compare its `.millennium/Dist/index.js` with the official release's before trying it in Steam. The build renames variables, so compare the size, the strings and the CSS. `[].content` in the script is a file the build should have embedded and didn't find; the `steam-plugins` check fails on it.

## A plugin's place in Steam moves between versions

Read the README of the pinned version for where the plugin shows. Achievement Groups 2.2.0 has no tab: it replaces the achievements list opened from the Library, with a "Show Steam view" switch above it, and leaves the Store page alone.

## Whether Steam's browser installed an extension

A Steam extension declared in `programs.steam.extensions` is a file named `<id>.json` in `External Extensions/`, in the browser's profile (`~/.local/share/Steam/config/htmlcache/`). Tested on hogwarts in #156, with Chromium 126: after a restart of Steam, the browser downloads and enables what the files name, without a prompt. Deleting a file uninstalls its extension at the next restart, so dropping one from the list does too.

What the browser made of the files is in the profile's preferences, written up to a few minutes late:

```sh
jq -r '.extensions.settings[] | select(.location != 5) | [.manifest.name, .manifest.version, .location, .state] | @tsv' \
  ~/.local/share/Steam/config/htmlcache/Default/Preferences
```

`location` is 6 for an extension installed from a file and 1 for one installed by hand; a file takes over one installed by hand. 4, with no name, is the one Extendium loads for itself, and 5 is the browser's own. `state` 1 is enabled. An extension with a file and no entry wasn't installed.

To test the mechanism, use an extension that isn't installed, so that only the file can explain it.
