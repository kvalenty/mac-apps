Source: subagent agent-afb9935e52aeca7c2, SubagentHandback call toolu_01T95itnnqXUi3fm4hmQrEra, finished (2026-12-26T16:55:31.187Z), session 164d0dc3-378c-4f94-8305-b5f21cbaa0c2

# Security review: ClipShelf glass panel with a list and a preview

**No HIGH or MEDIUM vulnerabilities newly added by this change were found at confidence 8/10 or above.**

This was a static review only: nothing was built or run.

## Considered and dropped

Confidence is for "this is a real, reportable vulnerability".

| Candidate | Location | Why dropped | Confidence |
|---|---|---|---|
| Untrusted copied file parsed by the thumbnail service | `ClipShelf/Sources/ClipShelfKit/Preview.swift`, `systemThumbnail` | This is real new attack surface: any file type with a system thumbnail is now opened, on selection. An exploit still needs a separate bug in macOS's own parsers, the same ones Finder uses. ClipShelf already parsed copied PDFs, Office files and images on capture, before this change. | 3 |
| Pasteboard path pointing at a file the source app cannot read (borrowing ClipShelf's folder permissions) | `Preview.swift`, `loadFiles` | The thumbnail is only shown to the user in ClipShelf's own panel. It is not logged, written to disk by ClipShelf or returned to the app that set the pasteboard. | 2 |
| Symlink or file swap between `stat()` and opening | `Preview.swift`, `FileEntry.inspect` | `stat()` follows links and the later open is a separate step, but everything runs as the same user and the result only goes to the screen. No privilege is gained; the race is theoretical. | 2 |
| Crafted path causing network access through an automount or network volume | `Preview.swift`, `FileEntry.inspect` | It needs a local app that can already set file URLs, and a share that is already mounted. The `/net` automount is commented out in `/etc/auto_master` on this Mac. Existing paste and text-extraction code already touched such paths. | 2 |
| Private file contents left in the macOS thumbnail cache | `Preview.swift`, `systemThumbnail` | ClipShelf keeps thumbnails in memory only. The system cache is disclosed in the README, the spec and ADR 0001, and the owner accepted previews through this service. | 3 |
| Copied text or file names interpreted as markup | `ClipShelf/Sources/ClipShelfKit/HistoryView.swift`, `PreviewPane`, `ClipRow` | They are passed to `Text` as `String` variables, so they are shown literally: no Markdown, links or HTML. Stored rich HTML/RTF is not rendered. | 1 |
| Stored-image path traversal | `HistoryView.swift`, `Thumbnails.load`; `HistoryStore.imageURL` | Stored images are named from a decoded `UUID`, not from pasteboard text. Rows now get a URL only for `.image` items, so they no longer open copied picture files. That is an improvement on the old cards. | 1 |
| Wrong entry pasted or deleted when the selection changes | `HistoryView.swift`, `PanelModel`; `AppController.swift`, `handleKey`, `paste` | Selection is by UUID, and `repairSelection` acts only when nothing valid is selected, so a new copy does not replace the chosen entry. A row click pastes that row's own item. The synthetic ⌘V code is unchanged. | 2 |
| Injection through the build target | `scripts/build-app.sh`, `min` | The value comes from a committed `Info.plist` and expands inside a quoted array element, so there is no word splitting or evaluation. Whoever can edit that file can already edit the script and sources. | 1 |
| Private data in the new screenshot | `docs/images/clipshelf.png` | The image was viewed. It shows generic entries (lease, invoice, shopping list, a `developer.apple.com` link) and no account names, paths or notifications. Its metadata holds only dimensions and a generic Apple "Display" colour profile. | 1 |
| Private data or secrets in committed text | docs, specs, ADR, READMEs, checks | No home folder paths, credentials or email addresses in the added lines. The documents quote the owner's design requests in Russian, with nothing sensitive in them. Both commits use the GitHub noreply address. | 1 |

**Privacy promises, checked in the code**
- The added lines contain no network code and no logging.
- The only new disk writes are in the self-checks, to temporary folders or the snapshot folder.
- Rows do not open the user's files.
- The preview opens a file only when it is a single regular file that is not cloud-only and has stayed selected for 150 ms.

**One thing the owner may want to confirm (not a finding):** the screenshot shows 8 entries, while the committed snapshot code creates 5, so it was not produced by that code as committed. Its contents look like sample data, but the repository alone cannot prove that.

## Reviewed

Commit `0b83894` (with `f4be991`), as `git diff origin/main...0b83894`.

- **Changed files, whole diff:** `ClipShelf/Info.plist`, `ClipShelf/README.md`, `README.md`, `scripts/build-app.sh`, `docs/backlog.md`, `docs/project-state.md`, `docs/decisions/0001-clipshelf-macos-26-and-file-previews.md`, `docs/discussions/2026-12-26-liquid-glass.md`, `docs/specs/clipshelf-glass-panel.md`, `docs/specs/kromka-glass-overlay.md`, `docs/images/clipshelf.png`, `ClipShelf/Sources/ClipShelfChecks/main.swift`.
- **Read in full at that commit:** `Preview.swift`, `HistoryView.swift` (also the `origin/main` version), `AppController.swift`, `PanelPlacement.swift`, `ClipItem.swift`, `Clipboard.swift`, `HistoryStore.swift`, `DocumentText.swift` and `TextRecognizer.swift` in `ClipShelf/Sources/ClipShelfKit/`; `scripts/build-app.sh`; `ClipShelf/build.sh`; `Kromka/Info.plist`; `.gitignore`.
