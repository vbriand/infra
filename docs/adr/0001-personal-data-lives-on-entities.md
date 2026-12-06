# Personal data lives on den entities, opinions stay in shared aspects

The shared aspects (the reusable application, hardware and service building blocks) are public and meant to be copied, but they carried valou's name, email, keys, devices and servers, so a second user on any host would have inherited them. We split what an aspect configures in two. The repo's opinions (aliases, themes, extensions, defaults) stay in the shared aspect as its base config. Identity, accounts and user-on-host facts live on the user entity: a typed `identity` for facts about the person (display name, email, GPG key), and den's generated per-aspect `settings`, whose path mirrors the aspect's path, for knobs. Host facts live on the host entity's `settings`. Aspects read these inside their class modules, so they stay plain attrsets (see `docs/den-gotchas.md`).

A fact whose value is secret is stored as the sops key name, never the value; the consuming aspect declares the secret and any template, and does nothing when the setting is null. A setting is added only when a value really differs between users or hosts; taste nobody varies stays the aspect's default. Opt-in named presets (the Ludusavi daily backup, audio effects) may carry opinions, but no identity or host data.

## Considered Options

- **Per-user files that re-state each app's whole config.** Rejected: the shared aspects would become near-empty shells, and every user would duplicate the repo's opinions, which then drift apart. Keeping taste in the aspect means a nearly generic aspect (git reads only name, email and key from `identity`) is deliberate, not unfinished.
