# ClipShelf

Clipboard history in the menu bar. Keeps text, images and files, and makes the text inside images and documents searchable. Everything stays on this Mac. Needs macOS 26 or later.

![The ClipShelf glass panel: a list of copied entries on the left, the first page of the selected PDF file on the right](../docs/images/clipshelf.png)

## Install

```bash
./build.sh install
```

On the first paste, allow ClipShelf in System Settings → Privacy & Security → Accessibility; **Allow Automatic Paste…** in the menu opens that list. Without it an entry is only copied and you press ⌘V yourself.

The installed copy starts at login. Turn that off in the menu.

## Use

Open the panel in one of three ways:

- rest the pointer on the display notch;
- rest the pointer on the menu bar icon;
- press ⌃⌘V, which also puts the cursor in the search field.

| Key or click | Action |
|---|---|
| click, ↩ | paste as it was copied |
| ⌥-click, ⌥↩ | paste text only: recognized text for an image, contents for a document |
| ↑ ↓, pointer | choose an entry |
| ← → | move the cursor in the search field |
| ⌘⌫ | delete the entry |
| esc | close |

The right side previews the selected entry: the text, the picture, the names of several files, or the system thumbnail of one file, usually its first page. A file that is missing, stored only in the cloud or has no thumbnail shows its icon.

Opened by the pointer, the panel closes when the pointer leaves it, and takes the keyboard only after a click in the search field.

Click the icon for the menu: pause recording, open on hover, start at login, clear the history.

## What is recognized

- Text in images, in Russian, English and Ukrainian.
- Text in single copied files up to 100 MB: PDF including scans, `doc`, `docx`, `odt`, `rtf`, `txt`, `md`, `csv`, `tsv`, `log`.
- At most 200,000 characters and 30 scanned pages per document. A cut text ends with a visible mark.

## Privacy

- No network code. Recognition uses the Vision framework on device.
- History is in `~/Library/Application Support/ClipShelf`, readable only by your user but not encrypted by the app: up to 500 entries and 1 GB of images.
- Content that password managers mark as concealed is skipped. A password copied from an ordinary note is not.

- The preview opens the selected copied file, so macOS may ask for access to Desktop, Documents or Downloads. ClipShelf keeps thumbnails only in memory; macOS may keep its own thumbnail cache.

## Problems

| Problem | Solution |
|---|---|
| An entry is copied but not pasted | Turn ClipShelf off and on in Accessibility |
| The text of a document is not found | Allow the folder in Privacy & Security → Files and Folders, then copy the file again |
| A file shows its icon instead of a preview | Allow its folder in the same place, or download it from the cloud |
| The icon is missing | The menu bar is full; the notch and ⌃⌘V still work |

## Uninstall

Turn off start at login, quit, then delete `/Applications/ClipShelf.app` and the history folder above.
