# Backlog

Open work that is not in a spec yet: ideas, priorities and deferred findings.

- Read it when proposing the next work item and when writing a spec, and name the lines that the work would close.
- One line per item: what, where, and the source (pull request and finding, or date).
- Remove a line in the pull request that closes it.

## Next

Nothing is chosen yet.

## ClipShelf

## Kromka

- Show the title and artist of the playing track in the overlay after a track switch. The owner listens in Spotify and in the browser. Spotify is thought to announce track changes to other apps (to be verified on macOS 26); browser media needs a private system interface that Apple has restricted, so the source needs an owner decision (owner, 2026-12-26).

## Build and process

Proposals from the project setup (2026-12-26), not decided:

- Format check: `swift-format` comes with the Command Line Tools; `swift-format lint` needs a configuration and a first formatting pass.
- CI on GitHub Actions: a macOS runner can compile both apps. Kromka's self-check needs a trackpad, so it would fail there unless the hardware part becomes optional.
