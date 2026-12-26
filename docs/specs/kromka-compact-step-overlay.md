# Spec: compact Kromka overlay for steps

**Status:** DECIDED (owner, 2026-12-26)

Owner-stated (source: chat, 2026-12-26): "когда переключаешь музыку баннер очень широкий, и текст с иконкой находится по левой стороны и может именно для этого сделать баннер уже и текст с иконкой размещать по центру?" (when switching music the banner is very wide and the text with the icon is on the left; maybe make the banner narrower just for this and center the text and the icon?). The pull-request package, with the same change for tabs, was approved: "Да, сначала баннер (Recommended)" (yes, the banner first).

## Objective
The overlay for a track or tab switch is as wide as its content needs.

## Scope
1. At the top and bottom edges, an overlay without a level bar fits its content instead of being 290 points wide. The icon and the text are centered in it.
2. "Next track", "Previous track", "Next tab" and "Previous tab" have the same overlay width, about 165 points.
3. Messages without a bar ("Needs Accessibility access", "Not available on this device") are centered too and wide enough for the whole text.
4. Kromka gets version 0.4.2.

## Non-goals
The overlay with a level bar, the left and right edges, position, timing, colors, and the title of the playing track (`docs/backlog.md`).

## Constraints
No third-party dependency, private API or new macOS permission.

## Edge cases
- The direction changes during one gesture: the width does not jump.
- A gesture at another edge starts before the overlay hides: the window keeps its size of 290 × 52 points at both horizontal edges, so nothing is cut off.

## Acceptance criteria and verification

| # | Criterion | Proof |
|---|---|---|
| 1 | The app builds and the self-checks pass | `./Kromka/build.sh check` |
| 2 | The four step overlays have one width of 160-170 points | self-check; negative run with the old fixed width |
| 3 | Both messages fit within 290 points, wider than a step | self-check |
| 4 | The overlay with a bar stays 290 × 52 and 58 × 230 | self-check |
| 5 | The icon and the text look centered | owner |
