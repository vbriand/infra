# Secrets are filed by who can read them

sops encrypts a whole file to the same recipients, so the recipients of a secret are those of the file it is in. nix-secrets therefore groups secrets into files by the set of keys allowed to read them, not by topic: `secrets.yaml` is readable by valou and hogwarts, `passwords.yaml` by valou and every host that includes `secrets.passwords`. The aspect that declares a secret names its file with `sopsFile`. When a new host needs a host secret, that secret moves to a file whose creation rule lists the host. A stolen beauxbatons (#82) then exposes only what its host key can read: valou's login password, never valou's GitHub key or Steam ID. Home secrets are a different matter: they are decrypted with the User's age key, so the way files are split never gives a host one. A host with no age key of the User (beauxbatons) gets no home secret, whatever file it is in.

A host's SSH host key is its age identity, so it is generated before install and stored in nix-secrets (`keys/ssh-host/<host>`, in a file no other host-to-be reads), then supplied to the install. The host's first boot already decrypts its secrets, which avoids a deadlock: with a key generated on first boot, the login password can't decrypt, so valou has no password and no sudo, and the Upgrade that would fix it asks for that sudo password. Reinstalling a host is repeatable for the same reason.

## Considered Options

- **One file, with every host as a recipient.** Rejected: every host can decrypt every secret, so losing the tablet exposes them all.
- **One file per host, holding copies of the secrets it needs.** Rejected: a secret shared by several hosts, such as a login password, is duplicated and must be re-encrypted in every copy when it changes.
- **Let `services.openssh` generate the host key on first boot, then add its recipient.** Rejected for the deadlock above. hogwarts' key was made this way and isn't stored yet.
