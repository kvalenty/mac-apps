# PR 4: Open Accessibility settings from the Allow button

**Class:** everything else (workflow item 3)
**Pull request:** https://github.com/kvalenty/mac-apps/pull/4
**Head SHA:** 4668225ee17d67b49de639deff87ff02e56250c4
**Spec:** `docs/specs/accessibility-button.md`, items 1-4
**Model:** Opus 5.6

Owner-stated (source: chat, 2026-12-26): the pull-request package for both apps is approved, "Да, запускай (Recommended)" (yes, start it).

## Scope

- Kromka and ClipShelf, `AppController.swift`: the button and the menu items that ask for the Accessibility permission also open its list in System Settings.
- Both `Info.plist` files: version 0.4.1. Both READMEs name the button.
- `scripts/build-app.sh`, the `build.sh` files and `.claude/settings.json` are unchanged.

The cause was read from the code, not reproduced: the button only asked macOS for its own prompt, and macOS may not show that prompt again.

## Choices made without asking

| Choice | In plain language | Alternative | Why this one | Stops working when |
|---|---|---|---|---|
| A paste in ClipShelf does not open System Settings | without the permission it shows only the system prompt, as before | open the list there too | System Settings would take the focus, and pressing ⌘V by hand would not reach the target app | — |

The address of the list is described in the spec. On the owner's macOS 26.7 the system's own Privacy & Security extension declares the old name `com.apple.preference.security` and accepts such addresses.

## Acceptance trace

| # | Criterion | Proof |
|---|---|---|
| 1 | Both apps build, the self-checks pass | the runs below |
| 2 | Each of the three items opens the list | owner |
| 3 | A paste without the permission does not open System Settings | by reading: `paste` calls only `askForAccessibility` |

| Scope item | Where |
|---|---|
| 1 Kromka | `Kromka/Sources/KromkaKit/AppController.swift`, `requestAccess`, used by the button and the menu |
| 2 ClipShelf | `ClipShelf/Sources/ClipShelfKit/AppController.swift`, `openAccessibilitySettings` |
| 3 The prompt stays | both |
| 4 Version, READMEs | both `Info.plist` files and READMEs |

## Checks

On the code of 4668225, outside the sandbox, 2026-12-26:

- `./Kromka/build.sh check`: 35 ok, "All checks passed".
- `./ClipShelf/build.sh check`: 61 ok, "All checks passed".

The spec names no negative run; no self-check opens System Settings. There is no linter, format check or CI.

## Quality review

| Pass | Command | SHA | Review file | Context after the pass |
|---|---|---|---|---|
| first | `/code-review high --max-findings all` | 4668225 | `docs/reviews/pr-4-first-4668225.md` | about 258,000 tokens |
| security | `/security-review`, run by one Opus subagent | 4668225 | `docs/reviews/pr-4-security-4668225.md` | about 78,000 tokens in the subagent |

The first pass reported no findings. By default the review command leaves nits and bugs older than the change out of its report; it was run with that default. The security pass reported no vulnerability. No code changed after the passes, so there is no fix pass. These are the agent's own checks, not an independent review.

## Not verified

- The agent did not click the button or the menu items; the owner did, see the validation.

## Owner's hand checks

1. Kromka without the permission: **Allow** in the settings opens the Accessibility list. After turning Kromka on, the warning disappears within about 10 seconds.
2. ClipShelf without the permission: "Allow Automatic Paste…" in the menu opens the same list.

## Validation: owner

2026-12-26, at 4668225ee17d67b49de639deff87ff02e56250c4, after the owner installed version 0.4.1 of both apps with `./Kromka/build.sh install` and `./ClipShelf/build.sh install`: "Да, жду карточку" (yes, waiting for the card), in answer to whether the button now opens the settings.

## Merge record

- Merged SHA: 4668225ee17d67b49de639deff87ff02e56250c4, equal to the validated SHA and to the SHA in the merge card. Merge commit: 3a3aa7ffabaf6765daf62798532afc3924363985.
- The card came before the merge; the owner merged on 2026-12-26.
