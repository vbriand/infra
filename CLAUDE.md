## den

This repo is built on den. Before writing or debugging aspects, query den's docs with Context7 (`/denful/den`) and read `docs/den-gotchas.md`, which covers the silent failures the docs don't mention. To check a refactor, run `nix run .#compare-builds -- <ref>`.

## Agent skills

### Issue tracker

Issues are tracked in GitHub Issues on vbriand/infra (via `gh`). See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` + `docs/adr/` at the repo root. See `docs/agents/domain.md`.
