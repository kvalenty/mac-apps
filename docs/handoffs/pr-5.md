# PR 5: Kromka: compact, centered overlay for tracks and tabs

**Class:** everything else (workflow item 3)
**Pull request:** https://github.com/kvalenty/mac-apps/pull/5
**Head SHA:** 30ed7475aeb2ce8b7a1cf09a6f7042dff2f3763a
**Spec:** `docs/specs/kromka-compact-step-overlay.md`, items 1-4
**Model:** Opus 5.6

Owner-stated (source: chat, 2026-12-26): the pull-request package is approved, "Да, сначала баннер (Recommended)" (yes, the banner first). The title of the playing track is separate work, recorded in `docs/backlog.md`.

## Scope

- `Kromka/Sources/KromkaKit/LevelOverlay.swift`: without a bar at the top or bottom edge, the glass fits its content and the content is centered. The window itself stays 290 × 52 points and transparent.
- `Kromka/Sources/KromkaChecks/main.swift`: three self-checks for the overlay size.
- `Kromka/Info.plist`: version 0.4.2.
- `scripts/build-app.sh`, the `build.sh` files and `.claude/settings.json` are unchanged.

## Choices made without asking

| Choice | In plain language | Alternative | Why this one | Stops working when |
|---|---|---|---|---|
| Only the glass gets narrower, not the window | the invisible window around it keeps its size | resize the window for each text | no window movement during a gesture | a text needs more than 290 points; a self-check covers the present texts |
| Minimum width of 165 points | short texts get the width of the longest step text | exact fit for each text | the overlay does not jump when the direction changes | a longer step text is added |
| Icon and text 10 points apart instead of 14 | they read as one group | keep 14 | looks tighter when centered | — |

## Acceptance trace

| # | Criterion | Proof |
|---|---|---|
| 1 | The app builds, the self-checks pass | the run below |
| 2 | The four step overlays have one width of 160-170 points | self-check: 165 each; negative run |
| 3 | Both messages fit within 290 points, wider than a step | self-check: 220 and 221 |
| 4 | The overlay with a bar stays 290 × 52 and 58 × 230 | self-check |
| 5 | The icon and the text look centered | owner |

## Checks

At 30ed747, outside the sandbox, 2026-12-26: `./Kromka/build.sh check`: 38 ok, "All checks passed".

Negative run with the old fixed width, in the sandbox: "steps have one compact width [290.0, 290.0, 290.0, 290.0]" and "messages fit the overlay window [290.0, 290.0]" failed, "2 failed"; then undone. There is no linter, format check or CI.

## Quality review

| Pass | Command | SHA | Review file | Context after the pass |
|---|---|---|---|---|
| first | `/code-review high --max-findings all` | ab4cd12 | `docs/reviews/pr-5-first-ab4cd12.md`, not committed with this record | about 150,000 tokens |

The pass reported no important findings. By default the review command leaves nits and bugs older than the change out of its report; it was run with that default. The reviewed commit ab4cd12 was recreated as 30ed747 with identical content, with the owner's approval ("Пересоздать и запушить (Recommended)", recreate and push), because the sandbox had kept the commit hook from checking it. No code changed after the pass, so there is no fix pass. `/security-review` does not apply: the diff touches none of its areas. This is the agent's own check, not an independent review.

## Not verified

- The agent did not see the glass and the icon on a real screen; the owner did, see the validation.

## Owner's hand checks

1. Switch a track at the top edge, both ways: the overlay is narrow, the icon and the text are centered.
2. Volume or keyboard backlight at a horizontal edge looks as before.

## Validation: owner

2026-12-26, at 30ed7475aeb2ce8b7a1cf09a6f7042dff2f3763a, after the owner installed version 0.4.2 with `./Kromka/build.sh install`: "Всё ок, жду карточку" (all ok, waiting for the card), in answer to how the overlay looks now.

## Merge record

- Merged SHA: 30ed7475aeb2ce8b7a1cf09a6f7042dff2f3763a, equal to the validated SHA and to the SHA in the merge card. Merge commit: 4e9ce5aa02868cf63d3e21a92827667c1a03a48b.
- The card came before the merge; the owner merged on 2026-12-26.
