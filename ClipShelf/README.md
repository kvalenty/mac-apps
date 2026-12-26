# ClipShelf

Clipboard history in the menu bar. Keeps text, images and files, and makes the text inside images and documents searchable. Everything stays on this Mac.

![The ClipShelf panel below the display notch: cards with a link, an invoice image, a message and a PDF file](../docs/images/clipshelf.png)

## Install

```bash
./build.sh install
```

On the first paste, allow ClipShelf in System Settings → Privacy & Security → Accessibility. Without it an entry is only copied and you press ⌘V yourself.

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
| arrow keys | choose an entry |
| ⌘⌫ | delete the entry |
| esc | close |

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

## Problems

| Problem | Solution |
|---|---|
| An entry is copied but not pasted | Turn ClipShelf off and on in Accessibility |
| The text of a document is not found | Allow the folder in Privacy & Security → Files and Folders, then copy the file again |
| The icon is missing | The menu bar is full; the notch and ⌃⌘V still work |

## Uninstall

Turn off start at login, quit, then delete `/Applications/ClipShelf.app` and the history folder above.
