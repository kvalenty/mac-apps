import Foundation

/// Clipboard history kept in memory and mirrored to a private folder on disk.
@MainActor
public final class HistoryStore: ObservableObject {
    @Published public private(set) var items: [ClipItem] = []
    @Published public private(set) var lastError: String?

    private let folder: URL
    private let maxItems: Int
    private let maxImageBytes: Int
    private var historyFile: URL { folder.appendingPathComponent("history.json") }

    public init(folder: URL, maxItems: Int = 500, maxImageBytes: Int = 1_000_000_000) {
        self.folder = folder
        self.maxItems = maxItems
        self.maxImageBytes = maxImageBytes
        do {
            try FileManager.default.createDirectory(
                at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        } catch {
            lastError = error.localizedDescription
        }
        load()
    }

    public static var defaultFolder: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ClipShelf", isDirectory: true)
    }

    public func imageURL(for item: ClipItem) -> URL? {
        switch item.kind {
        case .image: return folder.appendingPathComponent("\(item.id.uuidString).png")
        case .files: return item.imageFilePath.map { URL(fileURLWithPath: $0) }
        case .text: return nil
        }
    }

    /// Adds an item on top. A repeated copy moves the existing entry instead.
    public func add(_ clip: CapturedClip) {
        if let index = items.firstIndex(where: { $0.fingerprint == clip.item.fingerprint }) {
            var existing = items.remove(at: index)
            existing.date = clip.item.date
            existing.sourceApp = clip.item.sourceApp
            existing.rich = clip.item.rich
            // The file may have changed since the last copy.
            if existing.kind == .files { existing.recognizedText = nil }
            items.insert(existing, at: 0)
        } else {
            if let png = clip.png, let url = imageURL(for: clip.item) {
                do { try writePrivate(png, to: url) } catch {
                    lastError = error.localizedDescription
                    return
                }
            }
            items.insert(clip.item, at: 0)
            trim()
        }
        save()
    }

    public func moveToTop(_ id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        var item = items.remove(at: index)
        item.date = Date()
        items.insert(item, at: 0)
        save()
    }

    public func setRecognizedText(_ text: String, for id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].recognizedText = text
        save()
    }

    public func delete(_ id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        removeImage(of: items.remove(at: index))
        save()
    }

    public func clear() {
        items.forEach(removeImage)
        items = []
        save()
    }

    private func trim() {
        var bytes = items.reduce(0) { $0 + $1.imageBytes }
        while items.count > 1, items.count > maxItems || bytes > maxImageBytes {
            let old = items.removeLast()
            bytes -= old.imageBytes
            removeImage(of: old)
        }
    }

    /// Only ever deletes our own PNG, never a file the user copied.
    private func removeImage(of item: ClipItem) {
        guard item.kind == .image, let url = imageURL(for: item) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    private func load() {
        guard let data = try? Data(contentsOf: historyFile) else { return }
        do {
            items = try JSONDecoder().decode([ClipItem].self, from: data)
        } catch {
            // Keep the unreadable file instead of overwriting it on the next save.
            let backup = folder.appendingPathComponent("history-unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: historyFile, to: backup)
            lastError = error.localizedDescription
        }
    }

    private func save() {
        do {
            try writePrivate(JSONEncoder().encode(items), to: historyFile)
            lastError = nil
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func writePrivate(_ data: Data, to url: URL) throws {
        try data.write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }
}
