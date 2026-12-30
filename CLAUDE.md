## den

This repo is built on den. Before writing or debugging aspects, read `docs/den-gotchas.md`, which covers the silent failures den's docs don't mention. Before using a den construct the neighbouring aspects don't (guards, policies, `provides`, schema, context arguments), also query den's docs with Context7 (`/denful/den`). Context7 may serve another den version's docs: when it disagrees with the code or lacks a feature, or before copying den code (helpers, generators), read the pinned version's docs under `$(nix flake archive --json | jq -r .inputs.den.path)/docs/src/content/docs/`. To check a refactor, run `nix run .#compare-builds -- <ref>`.

Before debugging Steam, a Steam plugin or a Steam extension on a host, or giving one a file to read, read `docs/steam-gotchas.md`: where their errors show, and what Steam's container hides.

Before proposing a design (grilling, specs, tickets) or settling its settings, tests or names, read `CODING_STANDARDS.md`: its rules bind design choices, not only review.

## Dev shell

`gh`, `nixfmt` and the other tools in `modules/dev.nix` are only on PATH inside the dev shell: run them as `nix develop --quiet -c <tool>`.

Committing runs `nix flake check` on the staged tree: let the commit be the final full run, and build single checks (`nix build .#checks.x86_64-linux.<name>`) while working.

valou's shell is fish: hand over multi-step commands as a script file with a bash shebang.

Work on an issue in a new worktree, `~/Projects/infra-<issue number>`, on a branch whose name starts with the number (`chore/88-…`): `main` is protected, and valou's Checkout holds their uncommitted work.

An Upgrade builds valou's Checkout (`~/Projects/infra`) as checked out there. To try a worktree's branch on this host first, Upgrade with `nh home switch <worktree>` (or `nh os switch <worktree>`).

## Agent skills

### Issue tracker

Issues are tracked in GitHub Issues on vbriand/infra. Read one with `gh issue view <number> --json number,title,body,labels,comments`; for any other operation, see `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` + `docs/adr/` at the repo root. See `docs/agents/domain.md`.
