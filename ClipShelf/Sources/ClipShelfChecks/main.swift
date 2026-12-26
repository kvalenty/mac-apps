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
    let visible = CGRect(x: 0, y: 0, width: 1512, height: 944)
    let corner = PanelPlacement.dropdown(centerX: 1480, visible: visible)
    check("panel under the icon stays on screen", visible.contains(corner))
    let notch = CGRect(x: 663, y: 950, width: 186, height: 32)
    let grown = PanelPlacement.belowNotch(notch)
    check("notch panel is centered and touches the top", grown.midX == notch.midX && grown.maxY == notch.maxY)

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
    add("Terminal", 190) { board.setString("git log --oneline --graph", forType: .string) }
    add("Finder", 65) { board.writeObjects([URL(fileURLWithPath: "/sample/Договор аренды.pdf") as NSURL]) }
    add("Telegram", 24) { board.setString("Встречаемся в субботу в 11:00 у входа в парк. Возьми воду и что-нибудь перекусить.", forType: .string) }
    add("Preview", 6) { board.setData(picture("Счёт на оплату\n№ 4815"), forType: .png) }
    if let id = store.items.first?.id { store.setRecognizedText("Счёт на оплату № 4815", for: id) }
    add("Safari", 1) { board.setString("https://developer.apple.com/documentation/vision", forType: .string) }

    for (name, style, inset) in [("notch", PanelStyle.notch, CGFloat(32)), ("dropdown", .dropdown, 0)] {
        let model = PanelModel(store: store)
        model.style = style
        model.topInset = inset
        model.expanded = true
        model.reset()
        model.move(1)
        let view = NSHostingView(rootView: HistoryView(model: model))
        view.frame = NSRect(x: 0, y: 0, width: PanelPlacement.width, height: PanelPlacement.contentHeight + inset)
        let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.contentView = view
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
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
    if CommandLine.arguments.count > 1 { try snapshots(to: URL(fileURLWithPath: CommandLine.arguments[1])) }
} } catch {
    print("FAIL ", error)
    failures += 1
}
print(failures == 0 ? "All checks passed" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)
