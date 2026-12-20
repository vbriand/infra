# Coding standards

Conventions to check in review. Formatting and evaluation are already enforced by `nix flake check` and the pre-commit hook, and commit messages (Conventional Commits, lines of at most 72 characters) by commitlint in the commit-msg hook and CI, so they're not listed here.

## Aspects

- **Content a user adds to a host goes under `provides.<host>`** (or `provides.to-hosts`), not directly on the user. Hosts only receive it that way; see `docs/den-gotchas.md`. A host-wide need of an aspect the user also includes, such as fish as every user's shell or Syncthing's firewall ports, is the host's own: the host includes that aspect itself, through `host-base` when every host needs it. The `dropped-nixos-content` check fails when a host gets neither.
- **Per-host choices live on the user's `provides.<host>`**: which games, desktop and gaming stack valou gets on hogwarts. A user's base aspect holds what follows them to every host.
- **Hardware facts live on the host entity** in `modules/hosts/hosts.nix`, typed by a `den.schema.host` module when aspects depend on their shape (`displays` in `modules/hosts/display.nix`), for example `displays.main = { connector; modes.native = { width; height; refreshRate; }; modes.esports = …; }`. Aspects read them, through `home.host` in standalone homes, rather than hardcoding values like `5120`. A value derived from a fact is computed from it, for example a Render scale of `2` applied to `displays.main.modes.native`.
- **Private values are sops key names, never literals**: emails, account identifiers (the Steam account ID) and hostnames that reveal an employer or client (the work git host) reach config through a setting naming their secret in nix-secrets, as `extraIdentities`' `emailSecret` and `hostSecret` do. Where the target only accepts a value, render it through a sops template or a link made at runtime. The repo is public, and a literal lands in the Nix store too. See `docs/adr/0001-personal-data-lives-on-entities.md`.
- **A read of an included aspect's settings says so in a comment**, as Steam and BoilR do for `steamgriddb`. The `settings-reads` check enforces the rest: an aspect reads only the settings of aspects it defines or includes, so a setting another aspect needs moves to that aspect.
- **An aspect includes the aspects whose content it needs**, rather than relying on each host to include them, as GameMode includes `hardware.display` for the `i2c` group its brightness hooks need. When the content is a User's choice (an app, a CLI tool), the shared aspect adapts to it instead: it guards on the home's own option, as fish's `cat` alias guards on `programs.bat.enable`. A tool with no home-manager module gets a `programs.<name>.enable` option from its aspect, which installs the tool only when it is on, so shared aspects can guard on it the same way, as better-commits does for fish's `ci` and `br` aliases. The option exists only in homes that include that aspect, so the guard reads it as `config.programs.<name>.enable or false`; without `or false`, every other home fails with "The option … does not exist".
- **An aspect that declares a sops secret or template includes `secrets`**, which holds only the wiring to the secret store, as syncthing does for its device key. The `sops` option exists only where `secrets` is included, and `lib.mkIf false` doesn't hide an undeclared option, so every home or host that gets the aspect without it fails with "The option `sops' does not exist", even with the secret's setting null. With no secret declared, sops-nix installs nothing, so the include costs nothing there. The `sops-includes` check enforces the include for files under `modules/aspects`. It can't map the files under `modules/users` and `modules/hosts` to their aspects, so those are reviewed by hand.
- **Nested aspects match their folder path**: `modules/aspects/applications/gaming/games/sulfur.nix` defines `den.aspects.applications.gaming.games.sulfur`.

## Games

- **One aspect per game**, `applications.gaming.games.<slug>`, holding only that game's `programs.steam.config.apps.<id>` and its files. A game doesn't include `steam`, and there's no aspect bundling all games.
- **Games are chosen per user and host**, in the user's games list (`modules/users/valou/games.nix`), wrapped in `whenSteam` so they only apply where Steam is present.
- **GameMode is on by default**, from `steam.nix`. A game sets `gamemode = false;` only to opt out, and never lists `gamemoderun` itself.
- **gamescope goes through `gamescopeWrapper`** (`modules/aspects/applications/gaming/gamescope.nix`): `output` is one of the Main display's modes, `render` (an absolute Render size) or `renderScale` (a Render scale of `output`) sets what the game draws at, and `flags` holds the rest.

## Naming

- **Names and comments use `GLOSSARY.md`'s terms**, and avoid the words it lists under _Avoid_: a Display mode, not a "resolution"; the Main display, not "the monitor".
- **`GLOSSARY.md` follows its own _Avoid_ lists**: a definition never uses its own term's avoided words to name the thing it defines (the Main display is not "the primary display"). Using one to describe a part is fine, as "resolution" does in Display mode.

## Packages

- **A temporary override of a nixpkgs package** (to stand in for a fix nixpkgs hasn't merged) goes inline in the aspect that installs it, not in an overlay. It applies only while `pkgs.<name>.version` equals the broken version, and otherwise `throw`s a message naming its file, so the Lock update that brings the fix also removes the override. A comment links the upstream fix. Compare versions by equality, not `lib.versionOlder`: Nix ranks `6.0.0` below `6.0.0-beta5.3`, so a stable release would slip past.

## Shared helpers

- **Helpers that aren't aspects are flake-parts module arguments** (`_module.args.<name>`), defined next to what they serve: `dag` in `dendritic.nix`, `whenSteam` in `steam.nix`, `gamescopeWrapper` and `scaledSize` in `gamescope.nix`, `homeConfigWith` in `modules/schema/home-config.nix`. A helper's name says what it returns.
- **Code copied from den's docs names its source**: a header comment cites the guide and the den change it follows, as `modules/schema/settings.nix` does for den #777, so drift from upstream shows when den moves.
- **Pure helpers have unit tests** in a sibling `<file>-tests.nix`, whose `checks` come from `unitTestChecks` (`modules/schema/unit-test-checks.nix`) with the `kind` that names what they cover: `helpers` here, `guards`, `fixture` and `settings` for the three rules below. `gamescope-tests.nix` does this for `scaledSize` and `gamescopeWrapper`.
- **A helper that reads den's data has a test against den itself**, besides its hand-built fixtures, as `settings-reads-tests.nix` runs `includedAspectPaths` on the real `den.aspects`. Hand-built fixtures encode what den was assumed to produce, so only the real data goes red when a den update reshapes it.
- **A shared aspect's guards have tests on both sides**: a home with the guarded tool gets the content, and a bare home without it doesn't. Build both with `homeConfigWith`, as `fish-tests.nix` does for fish's shortcuts. When the tool's aspect reads den context (`home`, `user`, `host`), set the option it provides by hand instead; see `docs/den-gotchas.md`.
- **An aspect with `nixos` content is tested on a fixture host** that includes it and publishes nothing (`intoAttr = [ ]`), checked for what the host ends up with, as `server-tests.nix` does for the SSH server, in its `fixture` check. The fixture also reaches an aspect no real host includes yet, which `unreached-aspects` otherwise fails on, so an aspect can land before its host. See `docs/den-gotchas.md` for building one.
- **A setting whose type encodes a rule has accept/reject tests** built on `settingsRejected` (or `settingsOf`) from `modules/schema/settings.nix`, as `nh-tests.nix` does for the Checkout.
- **Shell packages with logic have golden-file tests**: one folder per case in a sibling `<name>-tests/`, holding the inputs and the expected output, run by a `checks.<name>` that diffs the two, as `lock-changes.nix` does.
