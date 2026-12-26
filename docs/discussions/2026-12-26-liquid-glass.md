# Liquid Glass design for ClipShelf and Kromka

**Status:** DECIDED
**Project:** MacApps
**Opened:** 2026-12-26

## Question
The apps do not use Liquid Glass and look foreign on macOS 26; the ClipShelf history panel most of all. What should the panel and the Kromka level overlay look like?

## Context
- The ClipShelf panel is a 760-point black slab that grows out of the notch, always dark, with a horizontal row of cards. Without a notch it uses `regularMaterial`.
- The Kromka level overlay uses `regularMaterial`.
- Both apps support macOS 14 and later. The shared `scripts/build-app.sh` sets that target for both.

## Entries

### Owner — 2026-12-26 — Owner input
(relayed by Claude-Proposer)

- Request: "как-то в приложениях нет ликвид глесс, и оно выбивается из общего вида, окошко с историей копирования не очень подходит для макос, можешь пересмотреть дизайн?" (there is no Liquid Glass in the apps and they stand out from the general look; the copy history window does not suit macOS well; can you rethink the design?)
- Panel: "мне нравится вариант B, но там бы я хотел иметь возможность сделать превью файла" (I like option B, but I would like to be able to preview a file there).
- Preview: "Панель справа от списка (Recommended)" (a pane to the right of the list).
- Kromka: "Да, плашку уровня (Recommended)" (yes, the level overlay).
- Older macOS: "Только macOS 26 и новее" (only macOS 26 and later).

### Claude-Proposer — 2026-12-26 — Proposal
- Model: Opus 5.6 · Session: liquid-glass
- Independent review: none (single-agent project)
- Early Gate:
  - Is the API available without a dependency? `answered`: `glassEffect` is in the SwiftUI interface of the installed SDK, macOS 26.0 and later (Primary, local SDK, 2026-12-26).
  - Can the system draw file previews? `answered`: `QLThumbnailGenerator` is in the installed SDK (Primary, same date).
  - Does glass look right in a borderless, non-activating panel above the menu bar? `open`.
  - Current external state: the owner's Mac runs macOS 26 (2026-12-26).
  - Cheapest next check that could change direction: the first implementation step puts an empty glass panel on screen.
- Owner-stated constraints: see the Owner input above.
- Options:
  - A: the row of cards on a glass shelf below the menu bar.
  - B: a vertical list like Spotlight, with a preview of the selected entry.
- Trade-offs: A shows several pictures at once and changes less. B is closer to the system look and shows one entry large, but less of the others.
- Recommendation: B with a preview pane, as the owner chose, in two pull requests: `docs/specs/clipshelf-glass-panel.md`, then `docs/specs/kromka-glass-overlay.md`.
- Confidence: high for the layout, medium for the glass in this kind of window.
- To verify: the open Early Gate question, and readability over light and dark wallpapers.

## Decision (owner)
- Decision: both specs and the package for the first pull request are approved. Owner-stated (source: chat, 2026-12-26): "Да, утверждаю, делай (Recommended)" (yes, I approve, do it).
- Rationale: the panel should fit macOS and show a preview of a file (see Owner input). The question named the consequence that the preview opens the selected copied file and that macOS may ask for access to folders.
- Recorded in: `docs/specs/clipshelf-glass-panel.md`, `docs/specs/kromka-glass-overlay.md`; the ADR comes with the first pull request.
- Validator: owner (single-agent project)
- Next step: implement the ClipShelf spec on `feature/clipshelf-glass-panel`, on Opus.
