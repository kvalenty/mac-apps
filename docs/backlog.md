# Backlog

Open work that is not in a spec yet: ideas, priorities and deferred findings.

- Read it when proposing the next work item and when writing a spec, and name the lines that the work would close.
- One line per item: what, where, and the source (pull request and finding, or date).
- Remove a line in the pull request that closes it.

## Next

Nothing is chosen yet.

## ClipShelf

- `Sources/ClipShelfChecks`: the pictures from `build.sh check <folder>` use Russian sample data; switch it to English like the README pictures (PR 1, 2026-12-26).

## Kromka

## Build and process

Proposals from the project setup (2026-12-26), not decided:

- Format check: `swift-format` comes with the Command Line Tools; `swift-format lint` needs a configuration and a first formatting pass.
- CI on GitHub Actions: a macOS runner can compile both apps. Kromka's self-check needs a trackpad, so it would fail there unless the hardware part becomes optional.
