import AppKit
import QuickLookThumbnailing
import UniformTypeIdentifiers

/// One copied path as the preview shows it.
public struct FileEntry: Equatable, Sendable {
    public let path: String
    public var isFolder = false
    /// A regular file whose contents are on this Mac.
    public var isReadable = false

    var name: String { (path as NSString).lastPathComponent }

    var icon: NSImage {
        let type = UTType(filenameExtension: (path as NSString).pathExtension) ?? .data
        return NSWorkspace.shared.icon(for: isFolder && !type.conforms(to: .package) ? .folder : type)
    }

    /// Asks the file system about the path without opening the file.
    static func inspect(_ path: String) -> FileEntry {
        var entry = FileEntry(path: path)
        var info = stat()
        guard stat(path, &info) == 0 else { return entry }
        entry.isFolder = info.st_mode & S_IFMT == S_IFDIR
        // Opening a dataless file would download it from the cloud.
        entry.isReadable = info.st_mode & S_IFMT == S_IFREG && info.st_flags & UInt32(SF_DATALESS) == 0
        return entry
    }
}

public enum Preview {
    case text(String)
    /// nil when the stored picture cannot be read.
    case image(NSImage?)
    /// Without a thumbnail the file type icon is shown.
    case file(FileEntry, thumbnail: NSImage?)
    case files([FileEntry])
}

/// Prepares the preview of the selected entry. Pictures of the user's files stay in memory.
@MainActor
public final class PreviewLoader: ObservableObject {
    public static let maxCharacters = 20_000
    /// Size of the preview area, in points.
    static let size = CGSize(width: 408, height: 300)

    /// nil while a stored picture loads and when nothing is selected.
    @Published public private(set) var preview: Preview?
    private var task: Task<Void, Never>?
    private let delay: Duration
    private let thumbnail: (URL) async -> NSImage?

    /// - Parameter delay: passing over entries faster than this opens no files.
    public init(
        delay: Duration = .milliseconds(150),
        thumbnail: @escaping (URL) async -> NSImage? = PreviewLoader.systemThumbnail
    ) {
        self.delay = delay
        self.thumbnail = thumbnail
    }

    /// Drops the result that is still loading.
    public func cancel() { task?.cancel() }

    /// Replaces the preview. Only the latest call may publish a result.
    public func show(_ item: ClipItem?, imageURL: URL?) {
        cancel()
        guard let item else { return preview = nil }
        switch item.kind {
        case .text:
            preview = .text(String((item.text ?? "").prefix(Self.maxCharacters)))
        case .image:
            preview = nil
            start { [weak self] in
                let image = await Thumbnails.load(imageURL, maxPixels: Self.size.width * 2)
                guard !Task.isCancelled else { return }
                self?.preview = .image(image)
            }
        case .files:
            let paths = item.paths
            let known = paths.map { FileEntry(path: $0) }
            preview = known.count == 1 ? .file(known[0], thumbnail: nil) : .files(known)
            start { [weak self] in await self?.loadFiles(paths) }
        }
    }

    private func start(_ work: @escaping @MainActor () async -> Void) { task = Task { await work() } }

    private func loadFiles(_ paths: [String]) async {
        // A network volume can be slow to answer, and Swift's own few threads must not wait for it.
        let entries = await withCheckedContinuation { result in
            DispatchQueue.global(qos: .userInitiated).async { result.resume(returning: paths.map(FileEntry.inspect)) }
        }
        guard !Task.isCancelled else { return }
        guard entries.count == 1 else { return preview = .files(entries) }
        preview = .file(entries[0], thumbnail: nil)
        guard entries[0].isReadable, (try? await Task.sleep(for: delay)) != nil else { return }
        let image = await thumbnail(URL(fileURLWithPath: paths[0]))
        guard !Task.isCancelled, let image else { return }
        preview = .file(entries[0], thumbnail: image)
    }

    /// The picture Finder would show, or nil when the system has none for this format.
    public static func systemThumbnail(of url: URL) async -> NSImage? {
        let request = QLThumbnailGenerator.Request(
            fileAt: url, size: size, scale: 2, representationTypes: .thumbnail)
        return try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).nsImage
    }
}
