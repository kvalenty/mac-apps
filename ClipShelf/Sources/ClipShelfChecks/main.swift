// Self-checks. They use a private pasteboard and a temporary folder,
// so the real clipboard and history are never touched.
import AppKit
import ClipShelfKit
import PDFKit
import SwiftUI

var failures = 0
func check(_ name: String, _ ok: Bool) {
    print(ok ? "ok   " : "FAIL ", name)
    if !ok { failures += 1 }
}

func picture(_ text: String) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: 900, pixelsHigh: 260, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor.white.setFill()
    NSRect(x: 0, y: 0, width: 900, height: 260).fill()
    (text as NSString).draw(at: NSPoint(x: 40, y: 60), withAttributes: [
        .font: NSFont.systemFont(ofSize: 52), .foregroundColor: NSColor.black,
    ])
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

@MainActor func run() throws {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.appendingPathComponent("clipshelf-\(UUID().uuidString)")
    defer { try? fm.removeItem(at: root) }
    let store = HistoryStore(folder: root)
    let board = NSPasteboard.withUniqueName()
    defer { board.releaseGlobally() }

    func copy(_ fill: () -> Void) -> CapturedClip? {
        board.clearContents()
        fill()
        return Clipboard.read(board, sourceApp: "Safari")
    }

    let text = copy {
        board.setString("Привет, clipboard", forType: .string)
        board.setData(Data("<b>Привет</b>".utf8), forType: .html)
    }
    check("text is captured", text?.item.text == "Привет, clipboard")
    guard let text else { return }
    store.add(text)

    let secret = copy {
        board.setString("hunter2", forType: .string)
        board.setString("", forType: .init("org.nspasteboard.ConcealedType"))
    }
    check("concealed content is skipped", secret == nil)

    let image = copy { board.setData(picture("Счёт на оплату 4815\nInvoice total"), forType: .png) }
    check("image is captured", image?.item.kind == .image)
    guard let image, let imageURL = store.imageURL(for: image.item) else { return }
    store.add(image)
    let found = try TextRecognizer.recognize(imageURL)
    print("      recognized:", found.replacingOccurrences(of: "\n", with: " | "))
    check("Russian and English are recognized", found.contains("Счёт на оплату 4815") && found.contains("Invoice total"))
    store.setRecognizedText(found, for: image.item.id)
    check("search finds text inside the image", store.items.filter { $0.matches("оплату invoice") }.map(\.id) == [image.item.id])

    let document = root.appendingPathComponent("Договор.pdf")
    try Data("x".utf8).write(to: document)
    let file = copy { board.writeObjects([document as NSURL]) }
    check("file is captured", file?.item.kind == .files && file?.item.paths.first?.hasSuffix("Договор.pdf") == true)
    guard let file else { return }
    store.add(file)

    store.add(text)
    check("repeated copy moves up, no duplicate", store.items.count == 3 && store.items[0].id == text.item.id)

    check("image pastes as text", Clipboard.write(store.items[2], asText: true, imageURL: imageURL, to: board)
        && board.string(forType: .string) == found)
    check("image pastes as image", Clipboard.write(store.items[2], asText: false, imageURL: imageURL, to: board)
        && board.data(forType: .png) == image.png)
    check("text keeps formatting", Clipboard.write(store.items[0], asText: false, imageURL: nil, to: board)
        && board.data(forType: .html) != nil)
    check("plain paste drops formatting", Clipboard.write(store.items[0], asText: true, imageURL: nil, to: board)
        && board.data(forType: .html) == nil)

    check("history survives restart", HistoryStore(folder: root).items == store.items)
    let mode = try fm.attributesOfItem(atPath: root.appendingPathComponent("history.json").path)[.posixPermissions] as? Int
    check("history file is private", mode == 0o600)

    store.delete(image.item.id)
    check("delete removes the stored image", !fm.fileExists(atPath: imageURL.path))
    store.clear()
    check("clear keeps the user's files", store.items.isEmpty && fm.fileExists(atPath: document.path))

    let small = HistoryStore(folder: root.appendingPathComponent("small"), maxItems: 2)
    for word in ["a", "b", "c"] {
        if let clip = copy({ board.setString(word, forType: .string) }) { small.add(clip) }
    }
    check("oldest items are trimmed", small.items.compactMap(\.text) == ["c", "b"])
}

/// A one-page PDF with the given drawing.
func pdf(_ url: URL, _ draw: () -> Void) {
    var box = CGRect(x: 0, y: 0, width: 595, height: 842)
    let context = CGContext(url as CFURL, mediaBox: &box, nil)!
    context.beginPDFPage(nil)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
    draw()
    NSGraphicsContext.current = nil
    context.endPDFPage()
    context.closePDF()
}

@MainActor func checkDocuments() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("clipshelf-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }

    let text = root.appendingPathComponent("text.pdf")
    pdf(text) { ("Договор аренды 2026" as NSString).draw(at: NSPoint(x: 50, y: 700), withAttributes: [.font: NSFont.systemFont(ofSize: 20)]) }
    check("PDF text", try DocumentText.extract(text).contains("Договор аренды 2026"))

    let scan = root.appendingPathComponent("scan.pdf")
    pdf(scan) { NSImage(data: picture("Счёт на оплату 4815"))!.draw(in: NSRect(x: 40, y: 500, width: 515, height: 149)) }
    check("scan has no text layer", (PDFDocument(url: scan)?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    check("scanned PDF is recognized", try DocumentText.extract(scan).contains("Счёт на оплату 4815"))

    let sample = NSAttributedString(string: "Резюме кандидата, second line")
    for (ext, type) in [("docx", NSAttributedString.DocumentType.officeOpenXML), ("doc", .docFormat), ("odt", .openDocument), ("rtf", .rtf)] {
        let url = root.appendingPathComponent("file.\(ext)")
        try sample.data(from: NSRange(location: 0, length: sample.length), documentAttributes: [.documentType: type]).write(to: url)
        check("\(ext) text", try DocumentText.extract(url) == sample.string)
    }

    let long = root.appendingPathComponent("long.txt")
    try String(repeating: "слово ", count: 50_000).write(to: long, atomically: true, encoding: .utf8)
    let cut = try DocumentText.extract(long)
    check("cut text is marked", cut.hasSuffix(DocumentText.cutMark))

    let store = HistoryStore(folder: root.appendingPathComponent("store"))
    let board = NSPasteboard.withUniqueName()
    defer { board.releaseGlobally() }
    board.clearContents()
    board.writeObjects([scan as NSURL])
    guard let clip = Clipboard.read(board, sourceApp: "Finder") else { return check("document is captured", false) }
    store.add(clip)
    check("document waits for its text", store.items[0].needsRecognition && store.items[0].plainText == nil)
    store.setRecognizedText("Счёт на оплату 4815", for: clip.item.id)
    check("search and text paste use the content", store.items[0].matches("4815") && store.items[0].plainText == "Счёт на оплату 4815")
    store.add(clip)
    check("copying the file again rereads it", store.items.count == 1 && store.items[0].needsRecognition)

    // 50 long documents: typing and copying must stay smooth.
    for index in 0..<50 {
        var item = clip.item
        item.id = UUID()
        item.fingerprint = "doc\(index)"
        store.add(CapturedClip(item: item))
        if index == 49 { store.items.forEach { store.setRecognizedText(cut, for: $0.id) } }
    }
    var start = Date()
    _ = store.items.filter { $0.matches("отсутствует") }
    let search = Date().timeIntervalSince(start)
    start = Date()
    store.moveToTop(store.items[5].id)
    print(String(format: "      50 long documents: search %.0f ms, save %.0f ms", search * 1000, Date().timeIntervalSince(start) * 1000))
}

func checkPanel() {
    let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
    let notch = CGRect(x: 663, y: 950, width: 186, height: 32)
    let visible = CGRect(x: 0, y: 0, width: 1512, height: 950)
    let icon = CGRect(x: 1464, y: 952, width: 32, height: 28)
    let corner = PanelPlacement.frame(centerX: icon.midX, visible: visible, notch: nil)
    check("panel under the icon is 8 points below the menu bar and stays on screen",
        corner.maxY == visible.maxY - 8 && visible.contains(corner) && corner.size == CGSize(width: 720, height: 440))
    let centered = PanelPlacement.frame(centerX: notch.midX, visible: visible, notch: notch)
    check("panel is centered 8 points below the notch", centered.midX == notch.midX && centered.maxY == notch.minY - 8)
    check("a hidden menu bar does not move the panel under the notch",
        PanelPlacement.frame(centerX: notch.midX, visible: screen, notch: notch) == centered)

    func crosses(_ trigger: CGRect, _ panel: CGRect) -> Bool {
        stride(from: trigger.midY, through: panel.maxY - 1, by: -0.5).allSatisfy { y in
            let pointer = CGPoint(x: trigger.midX, y: y)
            return PanelPlacement.isOnTrigger(pointer, trigger) || PanelPlacement.isOnPanel(pointer, panel)
        }
    }
    check("the pointer can cross the gap", crosses(notch, centered) && crosses(icon, corner))
    check("far from the panel is outside", !PanelPlacement.isOnPanel(CGPoint(x: 100, y: 700), centered))

    var hover = HoverTracker()
    func at(_ now: Double, trigger: Bool = false, panel: Bool = false, open: Bool) -> HoverTracker.Action {
        hover.update(onTrigger: trigger, onPanel: panel, isOpen: open, now: now)
    }
    check("passing over does not open", at(0, trigger: true, open: false) == .none && at(0.1, open: false) == .none)
    check("resting opens", at(1, trigger: true, open: false) == .none && at(1.25, trigger: true, open: false) == .open)
    check("panel stays while used", at(2, panel: true, open: true) == .none && at(9, panel: true, open: true) == .none)
    check("leaving closes", at(10, open: true) == .none && at(10.4, open: true) == .close)
    hover.disarm()
    check("dismissed panel does not pop back", at(11, trigger: true, open: false) == .none && at(12, trigger: true, open: false) == .none)
    check("it opens again after leaving", at(13, open: false) == .none && at(14, trigger: true, open: false) == .none
        && at(14.3, trigger: true, open: false) == .open)
}

/// Runs the main loop until `done` or for two seconds.
@MainActor func wait(_ done: () -> Bool) -> Bool {
    let end = Date().addingTimeInterval(2)
    while !done(), Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
    return done()
}

@MainActor func checkPreview() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("clipshelf-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: root) }
    func files(_ names: String...) -> ClipItem {
        var item = ClipItem(kind: .files, fingerprint: UUID().uuidString)
        item.paths = names.map { root.appendingPathComponent($0).path }
        return item
    }

    let loader = PreviewLoader()
    var long = ClipItem(kind: .text, fingerprint: "long")
    long.text = String(repeating: "a", count: 25_000)
    loader.show(long, imageURL: nil)
    if case .text(let shown) = loader.preview { check("text preview is cut at 20,000 characters", shown.count == 20_000) }
    else { check("text preview is cut at 20,000 characters", false) }

    let stored = root.appendingPathComponent("stored.png")
    try picture("Invoice").write(to: stored)
    let image = ClipItem(kind: .image, fingerprint: "image")
    loader.show(image, imageURL: stored)
    check("image preview is the stored picture", wait {
        if case .image(let picture?) = loader.preview { return picture.size.width == 816 } else { return false }
    })
    loader.show(image, imageURL: root.appendingPathComponent("gone.png"))
    check("unreadable stored picture has a placeholder", wait { if case .image(nil) = loader.preview { true } else { false } })

    pdf(root.appendingPathComponent("page.pdf")) {
        ("Page one" as NSString).draw(at: NSPoint(x: 50, y: 700), withAttributes: [.font: NSFont.systemFont(ofSize: 40)])
    }
    loader.show(files("page.pdf"), imageURL: nil)
    check("PDF gets a system thumbnail", wait {
        if case .file(_, let thumbnail?) = loader.preview { return thumbnail.size.height > thumbnail.size.width } else { return false }
    })

    // From here every thumbnail request is counted and answered by the check.
    var requested: [String] = []
    var answers: [String: CheckedContinuation<NSImage?, Never>] = [:]
    let manual = PreviewLoader(delay: .milliseconds(50)) { url in
        await withCheckedContinuation { answer in
            requested.append(url.lastPathComponent)
            answers[url.lastPathComponent] = answer
        }
    }
    func shown() -> (name: String, folder: Bool, width: CGFloat?)? {
        guard case .file(let entry, let thumbnail) = manual.preview else { return nil }
        return ((entry.path as NSString).lastPathComponent, entry.isFolder, thumbnail?.size.width)
    }
    func settle() { RunLoop.main.run(until: Date().addingTimeInterval(0.2)) }
    for name in ["a.txt", "b.txt", "c.txt", "odd.unknown"] { try Data("x".utf8).write(to: root.appendingPathComponent(name)) }
    try FileManager.default.createDirectory(at: root.appendingPathComponent("Folder"), withIntermediateDirectories: true)

    manual.show(files("missing.pdf"), imageURL: nil)
    settle()
    check("missing file shows its icon and is not opened",
        shown()?.name == "missing.pdf" && shown()?.width == nil && requested.isEmpty)
    manual.show(files("Folder"), imageURL: nil)
    settle()
    check("folder shows its icon and is not opened", shown()?.folder == true && shown()?.width == nil && requested.isEmpty)
    manual.show(files("a.txt", "Folder", "missing.pdf"), imageURL: nil)
    settle()
    if case .files(let entries) = manual.preview {
        check("several files are listed and not opened", entries.map(\.isFolder) == [false, true, false] && requested.isEmpty)
    } else { check("several files are listed and not opened", false) }

    manual.show(files("odd.unknown"), imageURL: nil)
    _ = wait { answers["odd.unknown"] != nil }
    answers["odd.unknown"]?.resume(returning: nil)
    settle()
    check("file without a thumbnail keeps its icon", shown()?.name == "odd.unknown" && shown()?.width == nil)

    requested = []
    manual.show(files("a.txt"), imageURL: nil)
    manual.show(files("b.txt"), imageURL: nil)
    manual.show(files("c.txt"), imageURL: nil)
    settle()
    check("passing over entries opens only the last file", requested == ["c.txt"])

    manual.show(files("a.txt"), imageURL: nil)
    _ = wait { answers["a.txt"] != nil }
    manual.show(files("b.txt"), imageURL: nil)
    _ = wait { answers["b.txt"] != nil }
    answers["b.txt"]?.resume(returning: NSImage(size: NSSize(width: 20, height: 20)))
    _ = wait { shown()?.width != nil }
    answers["a.txt"]?.resume(returning: NSImage(size: NSSize(width: 10, height: 10)))
    // Also the request left over from the previous check.
    answers["c.txt"]?.resume(returning: NSImage(size: NSSize(width: 30, height: 30)))
    settle()
    check("late thumbnail does not replace another entry's preview", shown()?.name == "b.txt" && shown()?.width == 20)

    try Data("x".utf8).write(to: root.appendingPathComponent("late.txt"))
    manual.show(files("late.txt"), imageURL: nil)
    _ = wait { answers["late.txt"] != nil }
    manual.cancel()
    answers["late.txt"]?.resume(returning: NSImage(size: NSSize(width: 40, height: 40)))
    settle()
    check("thumbnail that arrives after closing is dropped", shown()?.name == "late.txt" && shown()?.width == nil)
}

@MainActor func checkSelection() {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("clipshelf-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: root) }
    let store = HistoryStore(folder: root)
    for text in ["three", "two", "one"] {
        var item = ClipItem(kind: .text, fingerprint: text)
        item.text = text
        store.add(CapturedClip(item: item))
    }
    let ids = store.items.map(\.id)
    let model = PanelModel(store: store)
    func previewed() -> String? { if case .text(let text) = model.preview.preview { text } else { nil } }
    let rest = CGPoint(x: 5, y: 5)

    model.open(pointer: rest)
    check("opening selects and previews the newest entry", model.selection == ids[0] && previewed() == "one")
    model.hover(ids[2], pointer: rest)
    check("a row under a resting pointer is not selected", model.selection == ids[0])
    model.hover(ids[2], pointer: CGPoint(x: 6, y: 5))
    check("a moved pointer selects and previews", model.selection == ids[2] && previewed() == "three")
    model.move(-1, pointer: rest)
    check("arrows select and preview", model.selection == ids[1] && previewed() == "two")
    model.deleteSelected()
    check("deleting moves to the next entry", model.selection == ids[2] && previewed() == "three")
    model.query = "one"
    check("search previews the first match", model.selection == ids[0] && previewed() == "one")
    model.query = "nothing like this"
    check("nothing found has no preview", model.selected == nil && model.preview.preview == nil)
    model.close()
    model.query = ""
    check("a closed panel loads no preview", model.preview.preview == nil)

    var file = ClipItem(kind: .files, fingerprint: "file")
    file.paths = ["/sample/contract.pdf"]
    store.add(CapturedClip(item: file))
    store.setRecognizedText("zebra", for: file.id)
    model.open(pointer: rest)
    model.query = "zebra"
    check("search finds the text of a file", model.selected?.id == file.id)
    store.add(CapturedClip(item: file))
    model.repairSelection()
    check("an entry that no longer matches is not selected", model.selected == nil)
    store.setRecognizedText("zebra", for: file.id)
    model.repairSelection()
    check("it is selected again once its text is read", model.selected?.id == file.id)

    // Moving through search results must not search again for each lookup of the selected entry.
    for index in 0..<50 {
        var item = ClipItem(kind: .text, fingerprint: "long\(index)")
        item.text = String(repeating: "word ", count: 40_000) + "end"
        store.add(CapturedClip(item: item))
    }
    model.open(pointer: rest)
    model.query = "end"
    let start = Date()
    _ = model.visible
    let search = Date().timeIntervalSince(start)
    let lookup = Date()
    for _ in 0..<10 { _ = model.selected }
    check("finding the selected entry does not search the history", Date().timeIntervalSince(lookup) < search / 10)
}

/// Draws the panel with sample data into `folder`.
@MainActor func snapshots(to folder: URL) throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("clipshelf-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: root) }
    let store = HistoryStore(folder: root)
    let board = NSPasteboard.withUniqueName()
    defer { board.releaseGlobally() }
    func add(_ app: String, _ minutesAgo: Double, _ fill: () -> Void) {
        board.clearContents()
        fill()
        guard var clip = Clipboard.read(board, sourceApp: app) else { return }
        clip.item.date = Date().addingTimeInterval(-minutesAgo * 60)
        store.add(clip)
    }
    let lease = root.appendingPathComponent("Lease agreement.pdf")
    pdf(lease) {
        for (index, line) in ["Lease agreement", "", "1. The landlord lets the flat to the tenant.", "2. The rent is due on the first day of the month."].enumerated() {
            (line as NSString).draw(at: NSPoint(x: 60, y: 740 - CGFloat(index) * 34), withAttributes: [
                .font: index == 0 ? NSFont.boldSystemFont(ofSize: 30) : NSFont.systemFont(ofSize: 18),
            ])
        }
    }
    add("Terminal", 190) { board.setString("git log --oneline --graph", forType: .string) }
    add("Finder", 65) { board.writeObjects([lease as NSURL]) }
    add("Messages", 24) { board.setString("Meet on Saturday at 11:00 by the park entrance. Bring some water and a snack.", forType: .string) }
    add("Preview", 6) { board.setData(picture("Invoice 4815\nTotal due: $120.00"), forType: .png) }
    if let id = store.items.first?.id { store.setRecognizedText("Invoice 4815, total due: $120.00", for: id) }
    add("Safari", 1) { board.setString("https://developer.apple.com/documentation/vision", forType: .string) }

    // `cacheDisplay` draws neither the glass nor its text colors in the dark appearance,
    // so the pictures are light, on a plain background.
    for (name, row) in [("text", 2), ("image", 1), ("file", 3)] {
        let model = PanelModel(store: store)
        model.expanded = true
        model.open()
        model.move(row)
        let view = NSHostingView(rootView: HistoryView(model: model).background(Color(nsColor: .windowBackgroundColor)))
        view.frame = NSRect(origin: .zero, size: PanelPlacement.size)
        let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .aqua)
        window.contentView = view
        RunLoop.main.run(until: Date().addingTimeInterval(1))
        let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
        view.cacheDisplay(in: view.bounds, to: rep)
        try rep.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("\(name).png"))
    }
    for screen in NSScreen.screens {
        print("      screen \(screen.frame.size), notch height \(screen.safeAreaInsets.top)")
    }
}

checkPanel()
do { try MainActor.assumeIsolated {
    try run()
    try checkDocuments()
    try checkPreview()
    checkSelection()
    if CommandLine.arguments.count > 1 { try snapshots(to: URL(fileURLWithPath: CommandLine.arguments[1])) }
} } catch {
    print("FAIL ", error)
    failures += 1
}
print(failures == 0 ? "All checks passed" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)
