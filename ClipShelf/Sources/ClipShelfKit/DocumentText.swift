import AppKit
import PDFKit

/// Extracts text from documents, on device.
public enum DocumentText {
    static let wordTypes: [String: NSAttributedString.DocumentType] = [
        "docx": .officeOpenXML, "doc": .docFormat, "odt": .openDocument, "rtf": .rtf,
    ]
    static let plainExtensions: Set<String> = ["txt", "md", "csv", "tsv", "log"]
    static let extensions = plainExtensions.union(wordTypes.keys).union(["pdf"])

    static let maxFileBytes = 100_000_000
    public static let maxCharacters = 200_000
    /// Recognition takes about a second per page.
    static let maxScannedPages = 30
    /// Ends a text that was cut, so a partial paste is never mistaken for the whole document.
    public static let cutMark = "\n[…text cut by ClipShelf]"

    public static func extract(_ url: URL) throws -> String {
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size <= maxFileBytes else { return "" }

        let ext = url.pathExtension.lowercased()
        var text = ""
        var cut = false
        if ext == "pdf" {
            (text, cut) = try pdf(url)
        } else if let type = wordTypes[ext] {
            text = try NSAttributedString(url: url, options: [.documentType: type], documentAttributes: nil).string
        } else if plainExtensions.contains(ext) {
            var encoding = String.Encoding.utf8
            text = try String(contentsOf: url, usedEncoding: &encoding)
        }
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.count > maxCharacters {
            text = String(text.prefix(maxCharacters))
            cut = true
        }
        return cut ? text + cutMark : text
    }

    /// Reads each page's text layer and recognizes the pages that have none.
    private static func pdf(_ url: URL) throws -> (text: String, cut: Bool) {
        guard let document = PDFDocument(url: url), !document.isLocked else { return ("", false) }
        var pages: [String] = []
        var length = 0
        var scanned = 0
        for index in 0..<document.pageCount {
            if length > maxCharacters { return (pages.joined(separator: "\n\n"), true) }
            let text = try autoreleasepool { () -> String? in
                guard let page = document.page(at: index) else { return "" }
                if let layer = page.string?.trimmingCharacters(in: .whitespacesAndNewlines), !layer.isEmpty { return layer }
                guard scanned < maxScannedPages else { return nil }
                scanned += 1
                return try render(page).map(TextRecognizer.recognize) ?? ""
            }
            guard let text else { return (pages.joined(separator: "\n\n"), true) }
            if !text.isEmpty { pages.append(text) }
            length += text.count
        }
        return (pages.joined(separator: "\n\n"), false)
    }

    private static func render(_ page: PDFPage) -> CGImage? {
        let box = page.bounds(for: .cropBox)
        let turned = page.rotation % 180 != 0
        let size = turned ? CGSize(width: box.height, height: box.width) : box.size
        guard size.width > 0, size.height > 0 else { return nil }
        // About 180 dpi, less for oversized pages.
        let scale = min(2.5, 4000 / max(size.width, size.height))
        guard let context = CGContext(
            data: nil, width: max(1, Int(size.width * scale)), height: max(1, Int(size.height * scale)),
            bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: context.width, height: context.height))
        context.scaleBy(x: scale, y: scale)
        page.draw(with: .cropBox, to: context)
        return context.makeImage()
    }
}
