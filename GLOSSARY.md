# infra

Declarative configuration for valou's machines and the games run on them.

## Language

### People

**User**:
A person who logs into one or more hosts, with the facts that are true of them on all of those hosts (who they are, what they own, how they work).
_Avoid_: Account, login, member

**User on a host**:
What a User has on one host they log into: their login there, plus the facts that are only true on that host. A host decides which Users it has.
_Avoid_: Host user, local user

### Displays

**Main display**:
The display a host's games and login prompt are shown on, identified by its connector.
_Avoid_: Display (alone), screen, monitor, primary

**Side display**:
Any other display attached to a host. It is part of the desktop, but never shows games or the login prompt.
_Avoid_: Secondary display, second screen, monitor

**Display mode**:
A resolution and refresh rate a display's panel itself switches into, natively and without scaling.
_Avoid_: Resolution, profile

**Native mode**:
The Display mode every display has: the panel's full resolution. Games use the Main display's unless they ask for another.
_Avoid_: Default mode, standard mode

**Esports mode**:
An optional Display mode of the Main display that trades resolution for a higher refresh rate, for competitive games.
_Avoid_: Fast mode, dual mode, low-res mode

**Game brightness**:
The brightness a User wants on a host's Main display while one of their games runs under GameMode. It is a share of what that panel can do, so the same User may want a different value on each host.
_Avoid_: Gaming mode, game mode

**Desktop brightness**:
The brightness a User wants on a host's Main display the rest of the time.
_Avoid_: Desktop mode, normal brightness

### Keyboards

**Keyboard layout**:
The layout printed on the keys of a host's keyboard. A host has one, whichever Users log into it.
_Avoid_: Keymap, physical layout

**Typing layout**:
A layout a User can switch to with a hotkey instead of their host's Keyboard layout, which stays active by default. The keys type it by position, whatever is printed on them. The input method is what switches between the two, not a layout itself.
_Avoid_: Alternate layout, preferred layout

### Disks

**System disk**:
The disk a host boots and runs from, which an install wipes and lays out from scratch. A host has at most one; any other disk (hogwarts' games disk) keeps its data across installs.
_Avoid_: Root disk, boot disk, main disk, drive

### Games

**Render size**:
The resolution a game draws at before gamescope scales it to the Display mode's size. Changing it never changes the Display mode.
_Avoid_: Internal resolution, game resolution

**Render scale**:
A Render size given as a factor of a Display mode, so the same game config fits any host's Main display.
_Avoid_: Resolution scale, supersampling factor

**Mods folder**:
The folder that holds game mods that can't be fetched automatically (for example ones behind a Nexus Mods login), with one subfolder per game. Users put those mods there by hand. Every user of a host reaches the same Mods folder, wherever it is stored, and the games use the mods from there instead of each keeping a copy.
_Avoid_: Mods dir, mod cache, mod stash

**Steam plugin**:
An add-on that Millennium loads into the Steam client.
_Avoid_: Extension, addon, mod

**Steam extension**:
A Chrome extension that runs on the web pages Steam shows, such as the Store.
_Avoid_: Plugin, addon

### Changes

**Lock update**:
Moving the repo's pinned inputs forward to newer versions. It changes what a host would get, but no host runs it until an Upgrade.
_Avoid_: Bump, flake update, auto-update

**Checkout**:
A user's copy of this repo on a host, kept in their home. The Upgrades the user starts on that host build from it. A host too weak to build its own configuration has none.
_Avoid_: Flake path, repo path, working copy, clone

**Upgrade**:
Switching a host, or a user's home on it, to the configuration in a Checkout. It is always started by hand: on the host itself, or, for a host with no Checkout, on another host, whose Checkout builds it and sends it over.
_Avoid_: Update (of a host), rebuild, deploy
