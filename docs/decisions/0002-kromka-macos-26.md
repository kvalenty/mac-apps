# 0002 — Kromka needs macOS 26

**Status:** DECIDED
**Date:** 2026-12-26
**Discussion:** docs/discussions/2026-12-26-liquid-glass.md

## Context
The level overlay gets Liquid Glass (`glassEffect`), which exists only in macOS 26 and later. ADR 0001 made the same choice for ClipShelf and left Kromka on macOS 14 until its own change.

## Decision
Owner-stated (source: chat, 2026-12-26), recorded in the discussion:

- Kromka supports only macOS 26 and later: "Только macOS 26 и новее" (only macOS 26 and later). The answer was about both apps.
- The glass is for the level overlay: "Да, плашку уровня (Recommended)" (yes, the level overlay).

## Alternatives
- Support macOS 14 with `regularMaterial` as a fallback: two looks to maintain for a Mac that already runs macOS 26.

## Consequences
- Kromka 0.4 does not start on versions before macOS 26; version 0.3 stays in the Git history.
- OLD → NEW for one consequence of ADR 0001: "Kromka stays on macOS 14 until its own change" → Kromka needs macOS 26.
