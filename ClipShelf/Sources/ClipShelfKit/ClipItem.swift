import CryptoKit
import Foundation

public enum ClipKind: String, Codable {
    case text, image, files
}

public struct ClipItem: Codable, Identifiable, Equatable {
    public var id = UUID()
    public var date = Date()
    public var kind: ClipKind
    public var fingerprint: String
    public var sourceApp: String?
    /// Plain text for `.text` items.
    public var text: String?
    /// Formatted representations (RTF, HTML) keyed by pasteboard type.
    public var rich: [String: Data] = [:]
    /// Paths for `.files` items.
    public var paths: [String] = []
    /// Size of the stored PNG for `.image` items.
    public var imageBytes = 0
    /// nil: not processed yet. Empty: processed, no text found.
    public var recognizedText: String?

    public init(kind: ClipKind, fingerprint: String) {
        self.kind = kind
        self.fingerprint = fingerprint
    }

    static let imageExtensions: Set<String> = [
        "png", "jpg", "jpeg", "heic", "tiff", "tif", "gif", "bmp", "webp",
    ]

    /// Path of the copied file when it is a single picture.
    public var imageFilePath: String? {
        guard kind == .files, paths.count == 1,
              Self.imageExtensions.contains((paths[0] as NSString).pathExtension.lowercased())
        else { return nil }
        return paths[0]
    }

    /// Path of the copied file when it is a single readable document.
    public var documentPath: String? {
        guard kind == .files, paths.count == 1,
              DocumentText.extensions.contains((paths[0] as NSString).pathExtension.lowercased())
        else { return nil }
        return paths[0]
    }

    public var needsRecognition: Bool {
        recognizedText == nil && (kind == .image || imageFilePath != nil || documentPath != nil)
    }

    /// What "paste as text" produces.
    public var plainText: String? {
        switch kind {
        case .text: return text
        case .image: return recognizedText.flatMap { $0.isEmpty ? nil : $0 }
        case .files:
            if let found = recognizedText, !found.isEmpty { return found }
            return needsRecognition ? nil : paths.joined(separator: "\n")
        }
    }

    public var title: String {
        switch kind {
        case .text:
            let trimmed = (text ?? "").prefix(400).trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.replacingOccurrences(of: "\n", with: " ")
        case .image:
            guard let found = recognizedText else { return "Image, reading text…" }
            return found.isEmpty ? "Image without text" : found.replacingOccurrences(of: "\n", with: " ")
        case .files:
            return paths.map { ($0 as NSString).lastPathComponent }.joined(separator: ", ")
        }
    }

    /// Every word of the query must occur somewhere in the item.
    public func matches(_ query: String) -> Bool {
        let haystack = [text, recognizedText, sourceApp].compactMap { $0 } + paths
        return query.split(whereSeparator: \.isWhitespace).allSatisfy { word in
            haystack.contains { $0.localizedStandardContains(String(word)) }
        }
    }

    static func fingerprint(_ kind: ClipKind, _ data: Data) -> String {
        kind.rawValue + SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
