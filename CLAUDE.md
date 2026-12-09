## den

This repo is built on den. Before writing or debugging aspects, query den's docs with Context7 (`/denful/den`) and read `docs/den-gotchas.md`, which covers the silent failures the docs don't mention. To check a refactor, run `nix run .#compare-builds -- <ref>`.

## Dev shell

`gh`, `nixfmt` and the other tools in `modules/dev.nix` are only on PATH inside the dev shell: run them as `nix develop -c <tool>`.

An Upgrade builds valou's Checkout (`~/Projects/infra`) as checked out there. To try a worktree's branch on this host first, Upgrade with `nh home switch <worktree>` (or `nh os switch <worktree>`).

## Steam plugins

Before changing or debugging a Millennium plugin (`modules/aspects/applications/gaming/steam/assets/`), read `docs/steam-plugins.md`: its unit tests run on Node's ICU, not Steam's, and it covers inspecting Steam live.

## Agent skills

### Issue tracker

Issues are tracked in GitHub Issues on vbriand/infra (via `gh`). See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` + `docs/adr/` at the repo root. See `docs/agents/domain.md`.
