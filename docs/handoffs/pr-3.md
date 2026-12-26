# PR 3: Give the Kromka level overlay Liquid Glass

**Class:** everything else (workflow item 3)
**Pull request:** https://github.com/kvalenty/mac-apps/pull/3
**Head SHA:** e35a18e4bf61242ddf68a1e8909957ed05d61f72
**Spec:** `docs/specs/kromka-glass-overlay.md`, items 1-4
**Model:** Opus 5.6

Owner-stated (source: chat, 2026-12-26): the pull-request package is approved, "Да, запускай (Recommended)" (yes, start it).

## Scope

- `LevelOverlay.swift`: SwiftUI `glassEffect` instead of `regularMaterial`, no hand-drawn border, two corrections that the glass made necessary (see the choices).
- `Kromka/Info.plist`: version 0.4, macOS 26.0.
- `Kromka/README.md`, root `README.md`, ADR 0002.
- `scripts/build-app.sh`, the `build.sh` files and `.claude/settings.json` are unchanged.

`glassEffect` renders in the overlay window (borderless, non-activating, screen-saver level), so `NSGlassEffectView` is not used. The window already had the system shadow, so the overlay has an edge over a white window without the border.

## Choices made without asking

| Choice | In plain language | Alternative | Why this one | Stops working when |
|---|---|---|---|---|
| The new edge is laid out before the overlay appears | the overlay takes its new shape while still hidden, then slides in | leave the code as it was | with glass the whole background flew over from the previous edge; spec item 2 keeps the slide | SwiftUI no longer applies changes in `layoutSubtreeIfNeeded` |
| Empty part of the bar: opacity 0.4 instead of 0.12 | a denser fill, because glass fades it | keep 0.12 | at 0.12 it nearly disappeared. Spec item 2 keeps the colors; the number changed so that the look stays | the system glass changes how it blends fills |

Brightness difference between the empty part and the background next to it, scale 0-255, right edge, plain backdrop: over white in the light appearance 16 before, 4 with glass at 0.12, 16 at 0.4; over black in the dark appearance 29 before, 6 at 0.12, 21 at 0.4.

## Acceptance trace

| # | Criterion | Proof |
|---|---|---|
| 1 | Builds for macOS 26, the self-checks pass | the run below; `vtool` shows `minos` 26.0 |
| 2 | Readable at all four edges over a light and a dark window | owner; the agent looked at captures of all four edges, both appearances, both backdrops |
| 3 | Appears and hides as before | owner; the agent compared captures frame by frame with the old code |

| Scope item | Where |
|---|---|
| 1 Glass, no border | `LevelOverlay.swift` |
| 2 Size, position, icons, colors, timing, slide | code for size, position, icons and timing unchanged; slide and bar: see the choices |
| 3 macOS 26 | `Info.plist`, both READMEs, ADR 0002 |
| 4 Version 0.4, README | `Info.plist`, `Kromka/README.md` |

## Checks

On the code of e35a18e, outside the sandbox, 2026-12-26: `./Kromka/build.sh check`, 35 ok, "All checks passed", hardware levels included.

The spec names no negative run, and no self-check covers the look or the slide: `cacheDisplay` does not draw glass. A throwaway program outside the repository showed the app's own overlay over a drawn backdrop and captured only its own windows. It also moved one overlay right → left → right → top → bottom → left: every slide starts at its own edge.

There is no linter, format check or CI.

## Quality review

| Pass | Command | SHA | Review file | Context after the pass |
|---|---|---|---|---|
| first | `/code-review high --max-findings all` | 5a1b75a | `docs/reviews/pr-3-first-5a1b75a.md` | about 179,000 tokens |
| fix | `/code-review high --max-findings all 5a1b75a..e35a18e` | e35a18e | `docs/reviews/pr-3-fix-e35a18e.md` | about 198,000 tokens |

By default the review command leaves nits and bugs older than the change out of its report; it was run with that default, so the table does not cover them. `/security-review` was not needed: the diff touches none of its areas. These are the agent's own checks, not an independent review.

| id | pass | category | outcome | evidence |
|---|---|---|---|---|
| 1 | first | correctness | fixed | e35a18e: the empty part of the bar is visible again; captures and the measurement above, no self-check |

Nothing changed after the last pass.

## Not verified

- The agent did not try the installed app or real gestures; the owner did, see the validation.
- Reduce Motion, Reduce Transparency, Increase Contrast, a second display, full-screen apps.

The system glass picks its own shade: in the dark appearance over a white window it appears dark and turns light about 0.4 seconds later. Text stays readable in both shades. The code does not control this.

## Owner's hand checks

1. Install, then slide along all four edges over a light and a dark window: icon, bar and number are readable.
2. The overlay slides in from its own edge and disappears about a second after the fingers are lifted.
3. Dark appearance over a white window: is the change from dark to light glass acceptable?

## Validation: owner

2026-12-26, at e35a18e4bf61242ddf68a1e8909957ed05d61f72, after the owner installed version 0.4 with `./Kromka/build.sh install`: "Всё ок, жду карточку" (all good, waiting for the card). The answer covers the list of hand checks as a whole.

## Merge record

- Merged SHA: e35a18e4bf61242ddf68a1e8909957ed05d61f72, equal to the validated SHA and to the SHA in the merge card. Merge commit: 6ebd37dfeabafc498a6ab0390164526e5a8a9252.
- The card came before the merge; the owner merged on 2026-12-26.
