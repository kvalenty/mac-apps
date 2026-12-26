# Spec: Kromka glass level overlay

**Status:** DECIDED (owner, 2026-12-26; see the discussion)
**Discussion:** `docs/discussions/2026-12-26-liquid-glass.md`
**Order:** after `clipshelf-glass-panel.md` is merged; it uses the build target change from there.

## Objective
The level overlay matches the look of macOS 26.

## Scope
1. The overlay background is Liquid Glass instead of `regularMaterial`; the hand-drawn border is removed.
2. Size, position, icons, colors, timing and the slide from the edge stay the same.
3. Kromka needs macOS 26 or later (`LSMinimumSystemVersion`), and the root README says so for both apps.
4. Version 0.4 and Kromka's README.

## Non-goals
The settings window, gestures, actions, and the animation in the README, which does not show the overlay.

## Constraints
No third-party dependency, private API or new macOS permission.

## Implementation choices
SwiftUI `glassEffect`: the system draws the glass. The alternative is `NSGlassEffectView`; it is tried if the glass misbehaves in this window type.

## Edge cases
- The overlay never takes clicks or focus, as before.
- Reduce Motion: no slide. Reduce Transparency and Increase Contrast: left to the system glass.

## Acceptance criteria and verification

| # | Criterion | Proof |
|---|---|---|
| 1 | The app builds for macOS 26 and the existing self-checks pass | `./Kromka/build.sh check` |
| 2 | The overlay is readable at all four edges over a light and a dark window | owner |
| 3 | It appears and hides as before | owner |
