# PR 2: Give ClipShelf a glass panel with a list and a preview

**Class:** everything else (workflow item 3)
**Pull request:** https://github.com/kvalenty/mac-apps/pull/2
**Head SHA:** 6bbb344b2a5b6bd9b488ace3be01580ffb7b1ccc
**Spec:** `docs/specs/clipshelf-glass-panel.md`, items 1-9
**Model:** Opus 5.6

Owner-stated (source: chat, 2026-12-26): both specs and the pull-request package are approved, "Да, утверждаю, делай (Recommended)" (yes, I approve, do it).

## Scope

- The panel is one Liquid Glass surface with a list and a preview: `HistoryView.swift`, `Preview.swift` (new), `PanelPlacement.swift`, `AppController.swift`.
- `ClipItem.swift` got a public initializer for the self-checks.
- **`scripts/build-app.sh` changed:** the build target comes from `LSMinimumSystemVersion` of each app instead of a fixed 14.0.
- `ClipShelf/Info.plist`: version 0.4, macOS 26.0, usage descriptions that name the preview.
- Both READMEs, the picture, ADR 0001, the English sample data, one closed backlog line.

First step of the spec: an empty panel with SwiftUI `glassEffect` in a borderless, non-activating window above the menu bar was put on screen. The glass renders and follows both appearances, so `NSGlassEffectView` is not used.

## Choices made without asking

| Choice | In plain language | Alternative | Why this one | Stops working when |
|---|---|---|---|---|
| Time under the title | a row has two lines: title, then time | one line | with the buttons there is no room for both in 280 points | — |
| Copied files have a type icon in the list | a copied photo is shown as a picture only in the preview | a small picture in the row | a row would open the user's file, and could download it from the cloud | — |
| A pointer at rest selects nothing | after an arrow key or on opening, the pointer selects a row only once it moves | select whatever is under it | the list scrolls under the pointer and would undo the arrow key | — |
| 8 points below the lower of notch and menu bar | on the owner's Mac the menu bar ends 1 point below the notch, so the gap to the notch is 9 | measure from the notch only | stays inside the visible area, and works with a hidden menu bar | — |
| Window shadow | the system shadow, added when the opening animation ends | no shadow | a light panel over a white window had no edge | — |
| Cloud-only test by the `SF_DATALESS` file flag | macOS marks files whose contents are not on the Mac | iCloud-only API | covers other cloud services too | a service does not use the system's flag |
| No mark on a cut text preview | the preview ends after 20,000 characters | a closing note | pasting still gives the whole text | — |

The README picture was made by a throwaway program outside the repository that shows the app's own view over a drawn background and captures only its own two windows. The data is made up. The self-check pictures have a plain light background, because `cacheDisplay` draws neither the glass nor its dark text colors.

## Acceptance trace

| # | Criterion | Proof |
|---|---|---|
| 1 | 8 points below the notch or menu bar, inside the visible area | self-checks "panel under the icon…", "panel is centered 8 points below the notch", "a hidden menu bar…" |
| 2 | The pointer can cross the gap | self-check "the pointer can cross the gap" |
| 3 | Preview for each entry kind | self-checks for text, image, unreadable image, PDF, missing file, folder, several files, no thumbnail. Cloud-only: not covered, see below |
| 4 | A late thumbnail is dropped | self-checks "late thumbnail…", "thumbnail that arrives after closing…"; negative run |
| 5 | A PDF gets a thumbnail | self-check "PDF gets a system thumbnail" |
| 6 | Both apps build with their own target | both runs; `vtool` shows `minos` 26.0 for ClipShelf and 14.0 for Kromka |
| 7 | Glass is readable | owner; the agent looked at captures of both appearances over a white and a dark window |
| 8 | Hover, ⌃⌘V, typing, arrows and pasting | owner; the selection rules have self-checks |

## Checks

At 6bbb344, outside the sandbox, 2026-12-26:

- `./ClipShelf/build.sh check`: 61 ok, "All checks passed".
- `./Kromka/build.sh check`: 35 ok, "All checks passed".

Negative run on the code of 6bbb344 with two guards removed, then restored:

```text
FAIL  late thumbnail does not replace another entry's preview
FAIL  thumbnail that arrives after closing is dropped
FAIL  an entry that no longer matches is not selected
3 failed
```

There is no linter, format check or CI.

## Quality review

| Pass | Command | SHA | Review file | Context after the pass |
|---|---|---|---|---|
| first | `/code-review high --max-findings all` | 0b83894 | `docs/reviews/pr-2-first-0b83894.md` | about 246,000 tokens |
| security | `/security-review`, run by one Opus subagent | 0b83894 | `docs/reviews/pr-2-security-0b83894.md` | 115,000 tokens in the subagent |
| fix | `/code-review high --max-findings all 0b83894..7dd22f3` | 7dd22f3 | `docs/reviews/pr-2-fix-7dd22f3.md` | about 266,000 tokens |

By default the review command leaves out nits and bugs older than the change; it was run with that default. These are the agent's own checks, not an independent review.

| id | pass | category | outcome | evidence |
|---|---|---|---|---|
| 1 | first | correctness | fixed | 7dd22f3: the shadow is recomputed after the animation; no self-check, by reading only |
| 2 | first | correctness | fixed | 7dd22f3: file system calls run on a Dispatch queue; no self-check, by reading only |
| 3 | first | correctness | fixed | 7dd22f3: self-check "finding the selected entry does not search the history" |
| 4 | fix | correctness | fixed | 6bbb344: self-check and negative run "an entry that no longer matches is not selected" |

The security pass reported no vulnerability. **Changed after the last pass:** 6bbb344, 3 files, the fix of finding 4. There is no third pass.

## Not verified

- The installed app: hover, ⌃⌘V, pasting and the real history were not tried by the agent.
- A cloud-only file, and what macOS asks when a preview opens a file in Desktop, Documents or Downloads.
- Reduce Motion, Reduce Transparency, Increase Contrast, VoiceOver, a display without a notch.

## Owner's hand checks

1. Install, open by the notch, by the icon and by ⌃⌘V; move the pointer from the notch into the panel: it stays open.
2. Light and dark appearance, over a light and a dark window: everything is readable.
3. Select a text, a picture and a PDF from Downloads: the preview shows each. If macOS asks for access, allow it.
4. Type in the search field: ← → move the cursor, ↑ ↓ choose, ↩ pastes, ⌥↩ pastes text only.
5. If there is a cloud-only file: it shows an icon and is not downloaded.

## Validation: owner

2026-12-26, at 6bbb344b2a5b6bd9b488ace3be01580ffb7b1ccc, after the owner installed version 0.4 with `./ClipShelf/build.sh install`: "всё ок, присылай карточку на мерж" (all good, send the merge card). The answer covers the list as a whole; it does not say whether a cloud-only file was available to try.

## Merge record

- Merged SHA: 6bbb344b2a5b6bd9b488ace3be01580ffb7b1ccc, equal to the validated SHA and to the SHA in the merge card. Merge commit: 21734b62f1e02ccf5e31382d8d0c07a722a255b4.
- The card came before the merge; the owner merged on 2026-12-26.
