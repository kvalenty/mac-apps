# PR 1: Add pictures of both apps to the READMEs

**Class:** documentation-only (workflow item 3). No checks and no `/code-review` pass.
**Pull request:** https://github.com/kvalenty/mac-apps/pull/1
**Head SHA:** 3eaf56646df69adf67a87d018c6eab3ac2d2d8fe

## Scope

Owner-stated (source: chat, 2026-12-26, answer to "add screenshots to the README through the first pull request?"): "Да, добавь" (yes, add them). The package (branch, scope, commit message, title) was approved in chat the same day: "Да, открывай (Recommended)" (yes, open it).

| Decision item | Changed files |
|---|---|
| Pictures of both apps | `docs/images/clipshelf.png`, `docs/images/kromka.gif` |
| Shown in the READMEs | `README.md`, `ClipShelf/README.md`, `Kromka/README.md` |

## Choices made without asking

- Kromka is shown as an animation, because a still picture does not explain the gesture.
- The pictures were drawn by throwaway programs outside the repository that link the apps' own views, with made-up English sample data. `build.sh check <folder>` draws similar pictures, but the ClipShelf ones have Russian sample data.

## Not verified

How the pictures look on the GitHub page.

## Validation: owner

The owner merged the pull request on 2026-12-26 after the merge card, which asked them to look at the page and merge if it was fine. No separate validation answer was given in words.

## Merge record

- Merged SHA: 3eaf56646df69adf67a87d018c6eab3ac2d2d8fe, equal to the SHA in the merge card. Merge commit: 0a7a82f95c68976e09fc0d0b1bfabb9e6534a319.
- The card came before the merge.
