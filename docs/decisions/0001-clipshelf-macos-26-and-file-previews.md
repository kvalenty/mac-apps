# 0001 — ClipShelf needs macOS 26 and opens the selected file for its preview

**Status:** DECIDED
**Date:** 2026-12-26
**Discussion:** docs/discussions/2026-12-26-liquid-glass.md

## Context
The history panel did not look like a part of macOS 26, and it showed a copied file only as an icon with a name. Liquid Glass (`glassEffect`) exists only in macOS 26 and later. Until now only text recognition opened a copied file.

## Decision
Owner-stated (source: chat, 2026-12-26), recorded in the discussion:

- ClipShelf supports only macOS 26 and later: "Только macOS 26 и новее" (only macOS 26 and later).
- The panel previews the selected entry, files included. The preview opens the selected copied file through the system thumbnail service (`QLThumbnailGenerator`), and macOS may ask for access to Desktop, Documents or Downloads. The owner approved the spec with this consequence named: "Да, утверждаю, делай (Recommended)" (yes, I approve, do it).

## Alternatives
- Support macOS 14 with `regularMaterial` as a fallback: two looks to maintain for a Mac that already runs macOS 26.
- Show only icons: no access to files, but the owner asked for a preview.
- Draw previews with PDFKit and own code for each format: more code for fewer formats.

## Consequences
- ClipShelf 0.4 does not start on versions before macOS 26; version 0.3 stays in the Git history.
- `scripts/build-app.sh` takes the build target from each app's `Info.plist`, so Kromka stays on macOS 14 until its own change.
- A file is opened only when it is selected for 150 ms. Rows, folders, missing files and files stored only in the cloud are never opened.
- ClipShelf keeps thumbnails in memory only. macOS may keep its own thumbnail cache, which ClipShelf does not control.
