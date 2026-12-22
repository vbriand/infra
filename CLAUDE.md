## den

This repo is built on den. Before writing or debugging aspects, query den's docs with Context7 (`/denful/den`) and read `docs/den-gotchas.md`, which covers the silent failures the docs don't mention. Context7 may serve another den version's docs: when it disagrees with the code or lacks a feature, or before copying den code (helpers, generators), read the pinned version's docs under `$(nix flake archive --json | jq -r .inputs.den.path)/docs/src/content/docs/`. To check a refactor, run `nix run .#compare-builds -- <ref>`.

Before proposing a design (grilling, specs, tickets) or settling its settings, tests or names, read `CODING_STANDARDS.md`: its rules bind design choices, not only review.

## Dev shell

`gh`, `nixfmt` and the other tools in `modules/dev.nix` are only on PATH inside the dev shell: run them as `nix develop --quiet -c <tool>`.

Work on an issue in a new worktree, `~/Projects/infra-<issue number>`, on a branch whose name starts with the number (`chore/88-…`): `main` is protected, and valou's Checkout holds their uncommitted work.

An Upgrade builds valou's Checkout (`~/Projects/infra`) as checked out there. To try a worktree's branch on this host first, Upgrade with `nh home switch <worktree>` (or `nh os switch <worktree>`).

## Agent skills

### Issue tracker

Issues are tracked in GitHub Issues on vbriand/infra (via `gh`). See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` + `docs/adr/` at the repo root. See `docs/agents/domain.md`.
