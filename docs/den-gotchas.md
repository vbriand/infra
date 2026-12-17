# den gotchas

Behaviours of den, and of libraries used with it, that den's docs don't spell out. Each was found by experiment in this repo. Most fail **silently**: the aspect is skipped rather than reported, so the symptom is config missing from the build. `nix run .#compare-builds -- <ref>` shows that.

## Context arguments reach class modules, so keep aspects plain attrsets

valou's home is the standalone `den.homes.x86_64-linux."valou@hogwarts"`, with no home-manager inside NixOS. Probes in a shared aspect included by valou (den `d3ae8f9`) found that while that home is built, `host`, `user` and `home` are all bound, in both places they can be taken:

- in a class module: `homeManager = { user, home, host, ... }:` got `user.name = "valou"`, `home.host.name = "hogwarts"` and `host.name = "hogwarts"`. A `nixos = { host, user, ... }:` module got them in the hogwarts build too;
- in an aspect-level function, whether the whole aspect (`den.aspects.x = { user, ... }: { … }`) or an item in its `includes`, taking `host`, `user` or `home`.

`user` is the user's entry on the host (`den.hosts.<system>.<host>.users.<name>`), with the user's own `den.users.<name>` definitions merged into it, and `home.host` is the same host as `host`; `home.user` is that same user entry.

There is one silent exception: for an aspect reached through `valou.provides.hogwarts.includes` (rather than included by valou directly), a `homeManager = { user, ... }:` module is **dropped** from valou's standalone home, while a `homeManager = { home, ... }:` module in the same place is applied with `home.user` and `home.host` bound. So in `homeManager` modules, read entity facts through `home` (`home.user.identity`, `home.user.settings.<path>`, `home.host.settings.<path>`), which works wherever the aspect is included.

A `homeManager` block written directly in `provides.<host>`, rather than in an aspect it includes, does land in the standalone home: a probe (den `4b2873a`, #65) put `home.packages = [ pkgs.cowsay ]` in valou's `provides.hogwarts`, and cowsay showed up in valou@hogwarts and was absent without it.

The `nixos` side has no such exception: in an aspect a user reaches through `provides.to-hosts`, a `nixos = { host, user, ... }:` module gets both, with `user` the user whose aspect addressed the host (den `4b2873a`; `i18n.input-method` reads `user.settings` this way).

Read entity facts inside the class module, and leave the aspect itself a plain attrset:

```nix
den.aspects.example = {
  homeManager = { home, ... }: {
    programs.example.author = home.user.identity.displayName;
  };
};
```

Both forms build the same config, but an aspect written as a function is missed by aspect detection (`hasAspect`, behind the "when Steam" guard; see below).

## `hasAspect` misses aspects written as functions

`hasAspect den.aspects.X` (in `den.lib.policy.when` guards) returned false for `steam` while it was `{ user, ... }:`, even though `steam` was included. It saw `steam`'s own includes. A plain attrset aspect is detected.

When something needs to detect an aspect, keep that aspect a plain attrset. For the user's own account, use the `user` class, for example `user.extraGroups = [ "gamemode" ];`, instead of `{ user, ... }: { nixos.users.users.${user.userName} … }`.

## `hasAspect` doesn't see a host's aspects from the standalone home

den's reference says a guard sees "this entity's own subtree + ancestors", but the standalone home has no host above it. A probe (den `4b2873a`, #60) included `policy.when ({ hasAspect, ... }: hasAspect den.aspects.hardware.display) { … }` from Steam, which valou reaches through their role, while hogwarts includes `hardware.display` itself. In the hogwarts NixOS build the guard passed and its `nixos` content applied. In valou's standalone home it failed, and its `homeManager` content was dropped silently, even though `home.host` is bound there.

So don't gate `homeManager` content on an aspect the host includes. If the aspect needs it, list it in `includes` instead, as `applications.gaming.gamemode` does for `hardware.display`.

## The `user` class only reaches users from aspects they include

`user.extraGroups = [ "i2c" ];` in `hardware.display`, an aspect hogwarts includes directly, dropped `i2c` from valou silently. Steam's `user.extraGroups` works only because valou reaches Steam through their role. In an aspect a host includes, set user facts from the `nixos` module over `host.users`, as `hardware.display` does. Don't make the aspect a function, because the settings generator (`modules/schema/settings.nix`) only walks plain attrsets.

## `policy.when` treats functions as policies

`den.lib.policy.when pred [ … ]` routes any function item to the policy path, so an aspect written as a function (`{ home, ... }:`) is misclassified. Wrap each item in `den.lib.policy.include`; `whenSteam` in `modules/aspects/applications/gaming/steam.nix` does this.

A bare `policy.include` straight in an `includes` list, with no `when` around it, is dropped.

## Host content from a user needs `provides.<host>` and `mutual-provider`

Since den #694, `nixos` content that a user aspect writes stays with the user. A host receives what the user addresses to it through `provides.<host>` / `provides.to-hosts`, via `den.batteries.mutual-provider`. That battery is enabled for every host in `modules/defaults.nix`.

Something included directly on a user, rather than under `provides.<host>`, loses its `nixos` part. Without it, plasma's portal settings didn't reach hogwarts, and the build failed with a Flatpak assertion. The `dropped-nixos-content` check (`modules/schema/aspects.nix`) fails on such an aspect unless the host also gets it through its own includes or the user's `provides`. It reads includes as listed, so an aspect behind a guard such as `whenSteam` counts as reached by neither side.

## steam-config-nix per-app options need `submoduleWith`

To add options to every `programs.steam.config.apps.<id>` entry, as the `gamemode` default in `steam.nix` does, declare `attrsOf (lib.types.submoduleWith { modules = [ … ]; })`. `lib.types.submodule` fails with `conflicting shorthandOnlyDefinesConfig values`.

## A new secret needs a Lock update of nix-secrets

sops-nix reads secrets from the nix-secrets revision pinned in `flake.lock`, not from what was pushed to nix-secrets. When it installs secrets (at activation for a host, at login for a home), sops-nix checks every declared secret before installing any of them. So a key missing from the pinned `secrets.yaml` installs **none** of that host's or home's secrets: for valou@hogwarts, the SSH key, the Syncthing key and every template went missing along with the new one.

When an aspect starts reading a new secret, push it to nix-secrets first, then do a Lock update of nix-secrets in the same commit with `nix run .#lock-secrets`. It fetches over SSH with your key loaded from sops into a throwaway agent, so it works even when the home's secrets, SSH key included, are broken. With `validateSopsFiles` on, building a sops manifest fails on a missing key. The `sops-manifests` check (`modules/dev.nix`) builds every manifest, so `nix flake check` and the pre-commit hook catch it before an Upgrade does. Evaluating a host or home alone doesn't, and neither does `compare-builds`.

Store every value as a string, even a number such as an account ID (`sops set secrets.yaml '["ids"]["steam"]' '"123"'`). sops-nix rejects any other type with "the value of key '…' is not a string" at install time, again installing none of the secrets. Building the manifest can't see the encrypted values, but each one carries its type in plain text, so the `sops-string-values` check fails on any non-string.

## The flake only sees tracked files

New files are invisible to the flake until they are in the index: stage them with a full `git add`. Nix builds the working tree, so uncommitted changes can hide a broken commit. The pre-commit hook (`nix run .#check-staged`) checks the staged tree instead.

An intent-to-add entry (`git add -N`) also makes the flake see the file, but lefthook's pre-commit then fails before any check runs: its `git stash create` stops on "Entry '<file>' not uptodate. Cannot merge.". If a new file belongs to a later commit, `git rm --cached` it before committing.

## Reading a game's generated config

`compare-builds` reports a changed game as an opaque `steam-app-wrapper-<id>` derivation. Evaluate the app's settings instead, which shows the gamescope args, launch args and patched files:

```sh
nix eval --json '.#homeConfigurations."valou@hogwarts".config.programs.steam.config.apps."<id>"'
```

The app id is the `programs.steam.config.apps."<id>"` key in the game's aspect.

## Reading a package as a host gets it

A host's `pkgs` carries its overlays and `allowUnfree`, which a hand-built `import inputs.nixpkgs { … }` misses. Read packages through the host instead:

```sh
nix eval --raw '.#nixosConfigurations.hogwarts.pkgs.steamWithMillennium.name'
```

## Reading a systemd unit as a host runs it

When a package ships its own unit (through `systemd.packages`, as `services.lact` does), `config.systemd.units."<name>".unit` holds only the NixOS settings, with no `ExecStart`: NixOS installs them as a `<name>.d/overrides.conf` drop-in over the package's unit. Build the host's `/etc` and read both:

```sh
etc=$(nix build --no-link --print-out-paths '.#nixosConfigurations.hogwarts.config.system.build.etc')
cat "$etc/etc/systemd/system/lactd.service" "$etc/etc/systemd/system/lactd.service.d/"*
```

## Reading what den resolved for a host or user

den's entities aren't part of any built configuration, so a wrong `identity` or `settings` value only shows through its effect. The `entities` flake output (`modules/schema/entities.nix`) exposes each host's `displays` and `settings`, and each of its users' `identity` and `settings`:

```sh
nix eval --json '.#entities.hogwarts.users.valou.settings'
```

Use it to check a setting's path and value before reading it from an aspect.

To find who includes an aspect, or which aspects a host resolves and through which include, its users' scopes included, read its aspect tree rather than grepping `includes`, which misses roles and `provides`:

```sh
nix eval --raw '.#entities.hogwarts.aspectTree'
```

Each aspect is listed under the one that includes it: `hardware/audio/effects` under `valou/hogwarts` means it comes from valou's `provides.hogwarts`. A game included through a `whenSteam` guard is listed at the top level, because den records no includes on the guard. The `unreached-aspects` check (`modules/schema/aspects.nix`) fails on an aspect of this repo with content of its own that no host or home resolves. It reads the same lists, so it can't see content that is resolved but dropped on the way, such as a user's `nixos` content outside `provides.<host>` (see "Host content from a user needs `provides.<host>` and `mutual-provider`" above).

## Probing whether content lands

When den's docs don't settle whether some content reaches a build (a `policy.when` guard, an include across scopes), probe it before designing on it: the guard gotcha above contradicts den's reference. Add a throwaway module that puts a marker in each class you care about, with a negative control that must stay absent:

```nix
# modules/zz-probe.nix: stage it with `git add -N` so the flake sees it.
{ den, ... }:
let
  probe = name: ref:
    den.lib.policy.when ({ hasAspect, ... }: hasAspect ref) {
      homeManager.xdg.configFile."probe-${name}".text = name;
      nixos.environment.etc."probe-${name}".text = name;
    };
in
{
  den.aspects.zzprobeAbsent = { }; # the negative control, included nowhere
  den.aspects.applications.gaming.steam.includes = [
    (probe "display" den.aspects.hardware.display)
    (probe "absent" den.aspects.zzprobeAbsent)
  ];
}
```

Then list the markers that landed in the home and in the host:

```sh
nix eval --json '.#homeConfigurations."valou@hogwarts".config.xdg.configFile' \
  --apply 'f: builtins.filter (n: builtins.substring 0 5 n == "probe") (builtins.attrNames f)'
nix eval --json '.#nixosConfigurations.hogwarts.config.environment.etc' \
  --apply 'f: builtins.filter (n: builtins.substring 0 5 n == "probe") (builtins.attrNames f)'
```

Remove it with `git rm --cached modules/zz-probe.nix && rm modules/zz-probe.nix`, and record a surprising result as a gotcha here, with the den revision from `flake.lock`.

## Testing an aspect's `homeManager` module without den

`den.aspects.<path>.homeManager` is the plain module, so a test can build a bare home from it with `homeConfigWith` (`modules/schema/home-config.nix`), as `fish-tests.nix` does for fish and better-commits. That home has no den context: a module that takes `home`, `user` or `host` fails with `attribute 'home' missing`, but only when an option that reads it is evaluated, since module arguments are lazy. A probe (den `4b2873a`, #74) fed the `nh` aspect to `homeConfigWith`: `programs.nh.enable` evaluated to `true`, while `programs.nh.flake`, which reads `home.user.settings`, threw. So a passing test doesn't show that such a module evaluates in full. For an aspect that reads den context, set the option it provides by hand instead, as `fish-tests.nix` sets `programs.git.enable` in place of the git aspect.

## Testing an aspect's `nixos` content on a fixture host

A `nixos` module that reads `host` or `host.users` needs den's context, so test it on a den host that includes the aspect, as `server-tests.nix` does (den `956841b`, #85):

- `intoAttr = [ ]` keeps the host out of `nixosConfigurations`, so CI, the open ports check and compare-builds' builds skip it. It still shows in the `entities` output, and `shared-aspects-name-no-entity` leaves out its name and its users' names.
- Build it with `host.instantiate { modules = [ host.mainModule { nixpkgs.hostPlatform = host.system; } ]; }` from `config.den.hosts` in a test's `perSystem`. den's debug guide reads hosts through a `.#den` flake output, which this flake doesn't have; to look at a value while writing the test, expose it in the check's `passthru` and `nix eval` it there.
- `nixos.boot.isContainer = true` on the fixture's aspect lets its toplevel evaluate without a disk or a boot loader.
- A fixture user gets no account until its aspect includes `den.batteries.define-user`; without it, the toplevel fails NixOS' `isNormalUser` and `group` assertions.
- Set a User fact on `den.users.<name>`, not on the host's entry for the user: den merges it into `host.users.<name>`, the path a real User's facts take.

## Every entity has every aspect's settings

den's settings generator (`modules/schema/settings.nix`) walks the whole `den.aspects` tree, so every host and user has every aspect's `settings`, whether that aspect is included anywhere or not. Include an aspect for its class content: `steamgriddb` is included for the sops secret its `homeManager` declares, not to make its setting readable. A setting with nothing to configure on its own goes on the aspect it describes, or on a parent such as `applications.gaming` (`modsFolder`), never on an aspect added only to hold it.

## An aspect can't read its own name

den sets `name` and `meta.loc` on each aspect, but passes neither to the aspect's class modules or functions. When a value must match the aspect's name, such as a game's subfolder of the Mods folder, bind the name once and use it for both:

```nix
let
  game = "psychonauts";
in
{
  den.aspects.applications.gaming.games.${game}.homeManager =
    { home, ... }:
    let
      gameMods = gameModsFolder home game;
    in
    { … };
}
```

## An include's `meta.name` may be where it was listed

An entry of an aspect's `includes` carries its namespace in `meta.aspect-chain`, but its bare name is not always in `meta.name`. A trace (den `956841b`) of hogwarts' includes found `name = "passwords"` with `meta.name = "den.aspects.hogwarts.includes.[definition 1-entry 9]"`, and `meta.name = "den.aspects.secrets"` for a top-level aspect. boilr's include of `steamgriddb` had no `name` at all, and `meta.name = "steamgriddb"`. Code that reads which aspects an aspect includes goes through `includedAspectPaths` (`modules/schema/settings-reads.nix`), which takes `name` and falls back to `meta.name`.
