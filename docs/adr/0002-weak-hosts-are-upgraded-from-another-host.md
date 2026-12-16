# Weak hosts are Upgraded from another host

beauxbatons (a Galaxy TabPro S: Core m, 4 GB of RAM) is too weak to evaluate and build its own configuration, so it has no Checkout: its Upgrades are started on hogwarts, which evaluates and builds from its own Checkout and pushes the result with `nh os switch --target-host`. Because `nh home switch` has no `--target-host`, valou's home on such a host is built inside the host (Home Manager as a NixOS module) rather than as a standalone home, so one push switches both. hogwarts keeps its standalone home: the two shapes differ on purpose. Pushing needs an SSH server on the weak host that accepts valou's key, and switching it asks for valou's sudo password there.

## Considered Options

- **Start the Upgrade on the weak host, build on hogwarts (`--build-host`).** Rejected: it keeps the standalone home and the old meaning of Upgrade, but the weak host still evaluates the flake itself, which is slow and may not fit in 4 GB, and it needs its own Checkout.
- **Build the standalone home on hogwarts and copy and activate it by hand (`nix copy` plus remote activation).** Rejected: a bespoke script beside nh, for a gap nh may close.
