# den gotchas

Behaviours of den, and of libraries used with it, that den's docs don't spell out. Each was found by experiment in this repo. Most fail **silently**: the aspect is skipped rather than reported, so the symptom is config missing from the build. `nix run .#compare-builds -- <ref>` shows that.

## Standalone homes bind `home`, not `host` or `user`

valou's home is the standalone `den.homes.x86_64-linux."valou@hogwarts"`, with no home-manager inside NixOS. While that home is built, den binds `home` but not `host` or `user`, so an aspect written `{ host, ... }:` is skipped.

Read the host through `home.host` instead:

```nix
den.aspects.applications.gaming.games.fallout76 = { home, ... }: {
  homeManager = { pkgs, ... }: { /* home.host.displays.main.modes.native.width */ };
};
```

Context arguments only work on the aspect-level function. Inside a class module (`homeManager = { host, ... }:`) they are not available here either.

## `hasAspect` misses aspects written as functions

`hasAspect den.aspects.X` (in `den.lib.policy.when` guards) returned false for `steam` while it was `{ user, ... }:`, even though `steam` was included. It saw `steam`'s own includes. A plain attrset aspect is detected.

When something needs to detect an aspect, keep that aspect a plain attrset. For the user's own account, use the `user` class, for example `user.extraGroups = [ "gamemode" ];`, instead of `{ user, ... }: { nixos.users.users.${user.userName} … }`.

## `policy.when` treats functions as policies

`den.lib.policy.when pred [ … ]` routes any function item to the policy path, so an aspect written as a function (`{ home, ... }:`) is misclassified. Wrap each item in `den.lib.policy.include`; `whenSteam` in `modules/aspects/applications/gaming/steam.nix` does this.

A bare `policy.include` straight in an `includes` list, with no `when` around it, is dropped.

## Host content from a user needs `provides.<host>` and `mutual-provider`

Since den #694, `nixos` content that a user aspect writes stays with the user. A host receives what the user addresses to it through `provides.<host>` / `provides.to-hosts`, via `den.batteries.mutual-provider`. That battery is enabled for every host in `modules/defaults.nix`.

Something included directly on a user, rather than under `provides.<host>`, loses its `nixos` part. Without it, plasma's portal settings didn't reach hogwarts, and the build failed with a Flatpak assertion.

## steam-config-nix per-app options need `submoduleWith`

To add options to every `programs.steam.config.apps.<id>` entry, as the `gamemode` default in `steam.nix` does, declare `attrsOf (lib.types.submoduleWith { modules = [ … ]; })`. `lib.types.submodule` fails with `conflicting shorthandOnlyDefinesConfig values`.

## The flake only sees tracked files

New files are invisible to the flake until they are in the index: stage them with a full `git add`. Nix builds the working tree, so uncommitted changes can hide a broken commit. The pre-commit hook (`nix run .#check-staged`) checks the staged tree instead.

An intent-to-add entry (`git add -N`) also makes the flake see the file, but lefthook's pre-commit then fails before any check runs: its `git stash create` stops on "Entry '<file>' not uptodate. Cannot merge.". If a new file belongs to a later commit, `git rm --cached` it before committing.

## Reading a game's generated config

`compare-builds` reports a changed game as an opaque `steam-app-wrapper-<id>` derivation. Evaluate the app's settings instead, which shows the gamescope args, launch args and patched files:

```sh
nix eval --json '.#homeConfigurations."valou@hogwarts".config.programs.steam.config.apps."<id>"'
```

The app id is the `programs.steam.config.apps."<id>"` key in the game's aspect.
