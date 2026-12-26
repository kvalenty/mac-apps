# Spec: ClipShelf glass panel with a list and a preview

**Status:** DECIDED (owner, 2026-12-26; see the discussion)
**Discussion:** `docs/discussions/2026-12-26-liquid-glass.md`

## Objective
The history panel looks like a part of macOS 26 and shows the selected entry large enough to recognize it.

## Scope

1. **Glass.** One Liquid Glass surface with rounded corners on all sides. It follows the system light or dark appearance; the black background and the forced dark mode are gone. Rows and the preview have no glass of their own.
2. **Position.** The panel hangs 8 points below the notch, or below the menu bar on a display without one, and stays inside the visible area. `PanelStyle` and the notch inset are removed.
3. **Size.** 720 × 440 points: search field across the top, list of 280 points on the left, preview on the right, one line of hints at the bottom.
4. **Row.** Icon or small picture, one line of title, relative time. The selected row has the accent color and shows the buttons "Paste text only" (when there is recognized text) and "Delete". The buttons are in the row, because the pointer can select other rows on its way to the preview.
5. **Preview of the selected entry**, with the source app, the kind and the time below it:

   | Entry | Preview |
   |---|---|
   | Text | the text, scrollable, first 20,000 characters |
   | Image | the stored picture, fitted |
   | One file | the system thumbnail of the file, usually the first page, and the file name |
   | Several files | icons and names, scrollable |
   | Missing, unreadable or cloud-only file, folder, or no thumbnail | file type icon and name |

6. **Keys.** Up and down choose an entry. Left and right now always move the text cursor. ↩, ⌥↩, ⌘⌫ and esc work as before, as do a click and an ⌥-click on a row. A click on the preview does nothing.
7. **Opening and closing** by the notch, the icon and ⌃⌘V work as before, including the way across the 8-point gap.
8. **macOS 26 or later** for ClipShelf. `scripts/build-app.sh` takes the build target from `LSMinimumSystemVersion` in each app's `Info.plist` instead of a fixed 14.0. Kromka stays on 14.0 here.
9. **Records:** version 0.4; both READMEs with a new picture; an ADR for the macOS version and for reading files in the preview; the sample data of the self-check pictures in English (closes the backlog line).

## Non-goals
Turning PDF pages, opening files, Quick Look windows, new settings, changes to the history format, Kromka.

## Constraints
No third-party dependency, network code, private API or new macOS permission.

## Implementation choices

| Choice | In plain language | Alternative | Why this one | Stops working when |
|---|---|---|---|---|
| SwiftUI `glassEffect` | the system draws the glass | `NSGlassEffectView` | the panel is already SwiftUI | glass misbehaves in this window type; then the AppKit view is tried |
| `QLThumbnailGenerator` | macOS draws a picture of the file, as Finder does | `PDFKit` and own code per format | one call covers many formats | a format has no system thumbnail; the icon is shown |
| 150 ms delay, only the latest request counts | passing over rows does not open every file | request at once | less disk work, no stale picture | — |
| Thumbnails only in memory | ClipShelf writes no picture of the user's files | a disk cache | privacy | — |

**Privacy.** Today a card never opens the copied file; only text recognition does. The preview opens the selected file, so macOS may ask for access to Desktop, Documents or Downloads. The usage descriptions in `Info.plist` name the preview. macOS may keep its own thumbnail cache, which ClipShelf does not control.

## Edge cases
- Empty history, or nothing found: the message takes the place of the list and the preview.
- The selection changes or the panel closes while a thumbnail loads: the late result is dropped.
- A cloud-only file is not downloaded for a preview.
- Reduce Motion: no scaling. Reduce Transparency and Increase Contrast: left to the system glass.

## Acceptance criteria and verification

| # | Criterion | Proof |
|---|---|---|
| 1 | The panel is 8 points below the notch or menu bar and inside the visible area | self-check |
| 2 | The pointer can cross the gap without closing the panel | self-check |
| 3 | Each entry kind gets the preview from item 5, including a missing file and a folder | self-check |
| 4 | A late thumbnail never replaces the preview of another entry | self-check, negative run |
| 5 | A PDF made by the check gets a thumbnail | self-check |
| 6 | Both apps build with the target from their `Info.plist` | both `build.sh check` runs |
| 7 | Glass is readable over a light and a dark window, in both appearances | owner |
| 8 | Hover, ⌃⌘V, typing, arrows and pasting work | owner |

The first implementation step is an empty glass panel on screen. If the glass does not render there, work stops and the owner is asked.
