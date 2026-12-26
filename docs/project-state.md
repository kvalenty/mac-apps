# Project State

**Phase:** in use, both apps at 0.3
**Updated:** 2026-12-26, Claude-Proposer

> Living document, about 40 lines: edit sections in place at the end of each session; `Done` holds the last session only; no update logs or Handoff/Validation blocks (they go to `docs/handoffs/`). See MultiAgent/AGENTS.md, section 3.

## Done
- Project rules, workflow, backlog and permission settings created.
- Version 0.3 of both apps, at the owner's request in chat: English interface. Kromka: track and tab icons follow the direction; the direct Spotify mode of 0.2 is removed because it did not work for the owner, so tracks go through the media keys again.
- `./ClipShelf/build.sh check` and `./Kromka/build.sh check` pass outside the sandbox (2026-12-26). Before Git, so no pull request, `/code-review` or Handoff.
- Git: public repository `kvalenty/mac-apps`, MIT license, shared hooks installed.
- PR 1 merged: pictures of both apps in the READMEs (`docs/handoffs/pr-1.md`).

## In Progress
Liquid Glass design, decided by the owner on 2026-12-26; ClipShelf is being implemented on `feature/clipshelf-glass-panel`: `docs/discussions/2026-12-26-liquid-glass.md`, specs `clipshelf-glass-panel.md` and `kromka-glass-overlay.md`.

## Next Steps
1. Implement the ClipShelf spec, then the Kromka spec, one pull request each.

## Open Questions and Blockers
- Format check, CI: proposals in `docs/backlog.md`, "Build and process".
