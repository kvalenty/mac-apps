# Mac apps

Small personal apps for macOS 14 and later. They live in the menu bar, work offline and have no third-party dependencies.

| App | What it does | Shortcut |
|---|---|---|
| [ClipShelf](ClipShelf/README.md) | Clipboard history with text from images and documents | ⌃⌘V opens it |
| [Kromka](Kromka/README.md) | Volume, brightness and more by sliding two fingers along a trackpad edge | ⌃⌥⌘K pauses it |

### ClipShelf

![The ClipShelf panel below the display notch: cards with a link, an invoice image, a message and a PDF file](docs/images/clipshelf.png)

### Kromka

![Kromka settings: two fingers slide along the right edge of a drawn trackpad while the volume bar follows](docs/images/kromka.gif)

## Install

Needs the Xcode Command Line Tools (`xcode-select --install`), not Xcode itself.

```bash
./ClipShelf/build.sh install
./Kromka/build.sh install
```

Each command builds the app, puts it into `/Applications` and starts it. Run it again to update; settings and history are kept. After an update, macOS asks for the Accessibility permission again, because the apps are signed ad hoc and their signature changes with every build.

## Develop

| Command | Result |
|---|---|
| `./<App>/build.sh` | builds `<App>/build/<App>.app` |
| `./<App>/build.sh check` | builds and runs the self-checks |
| `./<App>/build.sh check <folder>` | also saves pictures of the interface to an existing folder |

Every app has the same layout: `Sources/<App>Kit` holds the code, `Sources/<App>` the entry point, `Sources/<App>Checks` the self-checks. The build itself is shared: [scripts/build-app.sh](scripts/build-app.sh).

## License

[MIT](LICENSE)
