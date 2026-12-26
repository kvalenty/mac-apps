# Backlog

Open work that is not in a spec yet: ideas, priorities and deferred findings.

- Read it when proposing the next work item and when writing a spec, and name the lines that the work would close.
- One line per item: what, where, and the source (pull request and finding, or date).
- Remove a line in the pull request that closes it.

## Next

Nothing is chosen yet.

## ClipShelf

## Kromka

- A gesture at another edge while the overlay is still visible is drawn in the old window and can be cut off, for example volume at the right edge within about 2 seconds after a track switch; `LevelOverlay.show` places the window only when it is hidden (`docs/handoffs/pr-6.md`, 2026-12-26).
- Show the title and artist after a track switch for media in the browser too; Spotify is done (`docs/specs/kromka-track-title.md`). It needs a private system interface that Apple has restricted, so the source needs an owner decision (owner, 2026-12-26).

## Build and process

Proposals from the project setup (2026-12-26), not decided:

- Format check: `swift-format` comes with the Command Line Tools; `swift-format lint` needs a configuration and a first formatting pass.
- CI on GitHub Actions: a macOS runner can compile both apps. Kromka's self-check needs a trackpad, so it would fail there unless the hardware part becomes optional.
