# Spec: Allow opens the Accessibility settings

**Status:** DECIDED (owner, 2026-12-26)

Owner-stated (source: chat, 2026-12-26): "меня никуда эта кнопка не перекидывает" (this button does not take me anywhere), about **Allow** in the Kromka settings. The fix was approved as a pull-request package for both apps: "Да, запускай (Recommended)" (yes, start it).

## Objective
A click on **Allow** always leads to the place where the permission is given.

## Scope
1. Kromka: **Allow** in the settings and "Allow Access…" in the menu open System Settings → Privacy & Security → Accessibility.
2. ClipShelf: "Allow Automatic Paste…" in the menu does the same.
3. The system prompt stays, because it adds the app to the list.
4. Both apps get version 0.4.1; both READMEs name the button.

## Non-goals
Giving the permission without the user, a stable signature that keeps the permission after an update, and any new permission.

## Edge case
A paste in ClipShelf without the permission shows only the system prompt, as before. System Settings would take the focus from the app that the user pastes into.

## Implementation choices
The list is opened with the address `x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility`. Apple does not document it, and no public call opens this list. The alternative is a text that explains the way. The address stops working if a macOS update renames the section; System Settings then opens elsewhere or not at all, and the README names the way.

## Acceptance criteria and verification

| # | Criterion | Proof |
|---|---|---|
| 1 | Both apps build and their self-checks pass | `./ClipShelf/build.sh check`, `./Kromka/build.sh check` |
| 2 | Each of the three items opens the Accessibility list | owner |
| 3 | A paste without the permission does not open System Settings | reading the code; owner |
