# infra

valou's NixOS hosts and homes, built with [den](https://github.com/denful/den). Terms such as Upgrade and Checkout are defined in [GLOSSARY.md](GLOSSARY.md).

## Upgrading beauxbatons

beauxbatons has no Checkout: it is too weak to build its own configuration ([ADR 0002](docs/adr/0002-weak-hosts-are-upgraded-from-another-host.md)). Upgrade it from hogwarts' Checkout, which builds it and pushes it over SSH, valou's home on it included:

```sh
nh os switch --target-host beauxbatons -H beauxbatons
```

It asks for valou's sudo password on beauxbatons.
