# Project State

**Phase:** in use, ClipShelf 0.4, Kromka 0.3
**Updated:** 2026-12-26, Claude-Proposer

> Living document, about 40 lines: edit sections in place at the end of each session; `Done` holds the last session only; no update logs or Handoff/Validation blocks (they go to `docs/handoffs/`). See MultiAgent/AGENTS.md, section 3.

## Done
- PR 2 merged: ClipShelf 0.4 has a Liquid Glass panel with a list and a preview, and needs macOS 26 (`docs/handoffs/pr-2.md`, ADR 0001). The owner validated the installed app.
- `scripts/build-app.sh` takes the build target from each app's `Info.plist`.

## In Progress
Nothing. The Liquid Glass design (`docs/discussions/2026-12-26-liquid-glass.md`) is half done: ClipShelf is merged, Kromka is not started.

## Next Steps
1. Implement `docs/specs/kromka-glass-overlay.md` (`DECIDED`) in its own pull request. It needs its own approved package.

## Open Questions and Blockers
- Format check, CI: proposals in `docs/backlog.md`, "Build and process".
