import ImageIO
import SwiftUI

@MainActor
public final class PanelModel: ObservableObject {
    @Published public var query = "" { didSet { selection = visible.first?.id } }
    @Published public var selection: UUID? { didSet { if selection != oldValue { showPreview() } } }
    @Published public var message: String?
    @Published public var expanded = false
    @Published var focusRequests = 0
    @Published var scrollRequests = 0
    public let preview: PreviewLoader
    let store: HistoryStore
    var onPaste: (ClipItem, Bool) -> Void = { _, _ in }
    /// Previews are loaded only while the panel is open.
    private var isOpen = false
    /// Where the pointer was when the keyboard last chose an entry.
    private var restingPointer: CGPoint?

    public init(store: HistoryStore, preview: PreviewLoader? = nil) {
        self.store = store
        self.preview = preview ?? PreviewLoader()
    }

    public var visible: [ClipItem] {
        query.isEmpty ? store.items : store.items.filter { $0.matches(query) }
    }

    /// Looked up by id, because `visible` searches the whole history. The selection is always a visible entry.
    public var selected: ClipItem? { store.items.first { $0.id == selection } }

    /// Starts from the newest entry.
    public func open(pointer: CGPoint = NSEvent.mouseLocation) {
        isOpen = true
        restingPointer = pointer
        query = ""
        message = nil
        scrollRequests += 1
        showPreview()
    }

    public func close() {
        isOpen = false
        expanded = false
        preview.cancel()
    }

    func focusSearch() { focusRequests += 1 }

    public func move(_ step: Int, pointer: CGPoint = NSEvent.mouseLocation) {
        let list = visible
        guard !list.isEmpty else { return }
        let current = list.firstIndex { $0.id == selection } ?? 0
        restingPointer = pointer
        selection = list[min(max(current + step, 0), list.count - 1)].id
        scrollRequests += 1
    }

    /// Ignores rows that scroll under a pointer at rest, so they do not undo the keyboard's choice.
    public func hover(_ id: UUID, pointer: CGPoint = NSEvent.mouseLocation) {
        guard pointer != restingPointer else { return }
        restingPointer = nil
        if selection != id { selection = id }
    }

    /// Keeps a visible entry selected after the history changed. A copied entry can stop matching the query.
    public func repairSelection() {
        guard isOpen else { return }
        let list = visible
        if !list.contains(where: { $0.id == selection }) { selection = list.first?.id }
    }

    public func deleteSelected() {
        let list = visible
        guard let index = list.firstIndex(where: { $0.id == selection }) else { return }
        store.delete(list[index].id)
        let left = visible
        selection = left.isEmpty ? nil : left[min(index, left.count - 1)].id
    }

    private func showPreview() {
        guard isOpen else { return }
        let item = selected
        preview.show(item, imageURL: item.flatMap(store.imageURL))
    }
}

public struct HistoryView: View {
    @ObservedObject var model: PanelModel
    @ObservedObject var store: HistoryStore
    @FocusState private var searchFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(model: PanelModel) {
        self.model = model
        self.store = model.store
    }

    public var body: some View {
        let items = model.visible
        VStack(spacing: 0) {
            header(count: items.count)
            Divider()
            if items.isEmpty {
                Text(store.items.isEmpty ? "Nothing here yet. Copy something." : "Nothing found.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                HStack(spacing: 0) {
                    list(items).frame(width: 280)
                    Divider()
                    if let item = model.selected {
                        PreviewPane(item: item, loader: model.preview)
                    } else {
                        Color.clear
                    }
                }
            }
            Divider()
            footer
        }
        .frame(width: PanelPlacement.size.width, height: PanelPlacement.size.height)
        .glassEffect(.regular, in: .rect(cornerRadius: 26))
        .scaleEffect(model.expanded || reduceMotion ? 1 : 0.9, anchor: .top)
        .opacity(model.expanded ? 1 : 0)
        .animation(reduceMotion ? nil : .spring(duration: 0.28, bounce: 0.12), value: model.expanded)
        .environment(\.locale, Locale(identifier: "en_US"))
        .onChange(of: model.focusRequests) { searchFocused = true }
    }

    private func header(count: Int) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Search history, images and documents", text: $model.query)
                .textFieldStyle(.plain)
                .focused($searchFocused)
            Text("\(count)").font(.caption).monospacedDigit().foregroundStyle(.secondary)
        }
        .font(.system(size: 17))
        .padding(.horizontal, 20)
        .frame(height: 50)
    }

    private func list(_ items: [ClipItem]) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(items) { item in
                        ClipRow(
                            item: item, imageURL: item.kind == .image ? store.imageURL(for: item) : nil,
                            selected: item.id == model.selection,
                            paste: { model.onPaste(item, $0) }, delete: model.deleteSelected)
                            .id(item.id)
                            .onContinuousHover { if case .active = $0 { model.hover(item.id) } }
                    }
                }
                .padding(8)
            }
            // Hovering also changes the selection, so scroll only for the keyboard and on opening.
            .onChange(of: model.scrollRequests) {
                if let id = model.selection { proxy.scrollTo(id) }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 14) {
            if let message = model.message ?? store.lastError {
                Text(message).foregroundStyle(.orange).lineLimit(1)
            } else {
                Text("Click or ↩ to paste")
                Text("⌥ for text only")
                Text("⌘⌫ to delete")
            }
            Spacer()
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 20)
        .frame(height: 30)
    }
}

struct ClipRow: View {
    let item: ClipItem
    /// The picture kept in the history. Files the user copied are never opened for a row.
    let imageURL: URL?
    let selected: Bool
    let paste: (_ asText: Bool) -> Void
    let delete: () -> Void

    private var hasTextAction: Bool { item.recognizedText?.isEmpty == false }

    var body: some View {
        HStack(spacing: 10) {
            icon.frame(width: 28, height: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title).font(.system(size: 13)).lineLimit(1)
                Text(item.date, format: .relative(presentation: .named, unitsStyle: .abbreviated))
                    .font(.system(size: 11))
                    .opacity(0.7)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.leading, 8)
        .padding(.trailing, selected ? (hasTextAction ? 62 : 36) : 8)
        .frame(height: 44)
        .foregroundStyle(selected ? Color(nsColor: .alternateSelectedControlTextColor) : .primary)
        .background {
            if selected {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .selectedContentBackgroundColor))
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { paste(NSEvent.modifierFlags.contains(.option)) }
        .overlay(alignment: .trailing) { if selected { actions } }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    @ViewBuilder private var icon: some View {
        switch item.kind {
        case .text: Image(systemName: "text.alignleft").font(.system(size: 16))
        case .image: RowPicture(url: imageURL)
        case .files: Image(nsImage: FileEntry(path: item.paths.first ?? "").icon).resizable()
        }
    }

    private var actions: some View {
        HStack(spacing: 2) {
            if hasTextAction { action("text.viewfinder", "Paste text only") { paste(true) } }
            action("trash", "Delete", delete)
        }
        .padding(.trailing, 8)
    }

    private func action(_ symbol: String, _ help: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(nsColor: .alternateSelectedControlTextColor))
                .frame(width: 24, height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}

private struct RowPicture: View {
    let url: URL?
    @State private var image: NSImage?

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
            } else {
                Image(systemName: "photo").font(.system(size: 16))
            }
        }
        .task(id: url) { image = await Thumbnails.row(url) }
    }
}

private struct PreviewPane: View {
    let item: ClipItem
    @ObservedObject var loader: PreviewLoader

    var body: some View {
        VStack(spacing: 0) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // A new entry starts at the top.
                .id(item.id)
            HStack(spacing: 4) {
                Text(item.sourceApp ?? "Clipboard").lineLimit(1)
                Text("·")
                Text(kind)
                Text("·")
                Text(item.date, format: .relative(presentation: .named, unitsStyle: .abbreviated))
                Spacer(minLength: 0)
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 16)
            .frame(height: 28)
        }
    }

    private var kind: String {
        switch item.kind {
        case .text: return "Text"
        case .image: return "Image"
        case .files:
            if case .file(let entry, _) = loader.preview, entry.isFolder { return "Folder" }
            return item.paths.count == 1 ? "File" : "\(item.paths.count) files"
        }
    }

    @ViewBuilder private var content: some View {
        switch loader.preview {
        case .text(let text):
            ScrollView {
                Text(text)
                    .font(.system(size: 13))
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding(16)
            }
        case .image(let image?):
            picture(image).padding([.horizontal, .top], 16)
        case .image(nil):
            Image(systemName: "photo").font(.system(size: 56)).foregroundStyle(.secondary)
        case .file(let entry, let thumbnail):
            VStack(spacing: 10) {
                if let thumbnail {
                    picture(thumbnail)
                } else {
                    Image(nsImage: entry.icon).resizable().frame(width: 96, height: 96)
                }
                Text(entry.name).font(.system(size: 13)).lineLimit(2).multilineTextAlignment(.center)
            }
            .padding([.horizontal, .top], 16)
        case .files(let entries):
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(entries.indices, id: \.self) { index in
                        HStack(spacing: 10) {
                            Image(nsImage: entries[index].icon).resizable().frame(width: 28, height: 28)
                            Text(entries[index].name).font(.system(size: 13)).lineLimit(1).truncationMode(.middle)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            }
        case nil:
            Color.clear
        }
    }

    /// Fitted, but never larger than the picture itself.
    private func picture(_ image: NSImage) -> some View {
        Image(nsImage: image).resizable().aspectRatio(contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .frame(maxWidth: image.size.width, maxHeight: image.size.height)
    }
}

/// Reduced copies of pictures, decoded off the main thread.
enum Thumbnails {
    private static let rows = NSCache<NSURL, NSImage>()

    static func row(_ url: URL?) async -> NSImage? {
        guard let url else { return nil }
        if let hit = rows.object(forKey: url as NSURL) { return hit }
        guard let image = await load(url, maxPixels: 56) else { return nil }
        rows.setObject(image, forKey: url as NSURL)
        return image
    }

    static func load(_ url: URL?, maxPixels: CGFloat) async -> NSImage? {
        guard let url else { return nil }
        let image = await Task.detached(priority: .userInitiated) { () -> CGImage? in
            let options = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixels,
            ] as CFDictionary
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            return CGImageSourceCreateThumbnailAtIndex(source, 0, options)
        }.value
        return image.map { NSImage(cgImage: $0, size: .zero) }
    }
}
