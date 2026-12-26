import ImageIO
import SwiftUI
import UniformTypeIdentifiers

@MainActor
public final class PanelModel: ObservableObject {
    @Published public var query = "" { didSet { selection = visible.first?.id } }
    @Published public var selection: UUID?
    @Published public var message: String?
    @Published public var style = PanelStyle.dropdown
    /// Height hidden behind the notch.
    @Published public var topInset: CGFloat = 0
    @Published public var expanded = false
    @Published var focusRequests = 0
    @Published var scrollRequests = 0
    let store: HistoryStore
    var onPaste: (ClipItem, Bool) -> Void = { _, _ in }

    public init(store: HistoryStore) { self.store = store }

    public var visible: [ClipItem] {
        query.isEmpty ? store.items : store.items.filter { $0.matches(query) }
    }

    public var selected: ClipItem? { visible.first { $0.id == selection } }

    public func reset() {
        query = ""
        message = nil
        scrollRequests += 1
    }

    func focusSearch() { focusRequests += 1 }

    public func move(_ step: Int) {
        let list = visible
        guard !list.isEmpty else { return }
        let current = list.firstIndex { $0.id == selection } ?? 0
        selection = list[min(max(current + step, 0), list.count - 1)].id
        scrollRequests += 1
    }

    public func deleteSelected() {
        let list = visible
        guard let index = list.firstIndex(where: { $0.id == selection }) else { return }
        store.delete(list[index].id)
        let left = visible
        selection = left.isEmpty ? nil : left[min(index, left.count - 1)].id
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

    private var isNotch: Bool { model.style == .notch }

    private var outline: UnevenRoundedRectangle {
        let top: CGFloat = isNotch ? 0 : 20
        return UnevenRoundedRectangle(
            topLeadingRadius: top, bottomLeadingRadius: 26, bottomTrailingRadius: 26, topTrailingRadius: top,
            style: .continuous)
    }

    public var body: some View {
        let items = model.visible
        VStack(spacing: 12) {
            header(count: items.count)
            if items.isEmpty {
                Text(store.items.isEmpty ? "Nothing here yet. Copy something." : "Nothing found.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                cards(items)
            }
            footer
        }
        .padding(.top, model.topInset + 12)
        .padding(.bottom, 12)
        .frame(width: PanelPlacement.width, height: PanelPlacement.contentHeight + model.topInset)
        .background {
            if isNotch { Color.black } else { Rectangle().fill(.regularMaterial) }
        }
        .clipShape(outline)
        .overlay { if !isNotch { outline.strokeBorder(.primary.opacity(0.12)) } }
        .scaleEffect(x: model.expanded || reduceMotion ? 1 : 0.3, y: model.expanded || reduceMotion ? 1 : 0.1, anchor: .top)
        .opacity(model.expanded ? 1 : 0)
        .animation(reduceMotion ? nil : .spring(duration: 0.28, bounce: 0.12), value: model.expanded)
        .environment(\.locale, Locale(identifier: "en_US"))
        .modifier(ForcedDark(active: isNotch))
        .onChange(of: model.focusRequests) { searchFocused = true }
    }

    private func header(count: Int) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Search history, images and documents", text: $model.query)
                .textFieldStyle(.plain)
                .focused($searchFocused)
            Text("\(count)").font(.caption).monospacedDigit().foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .frame(height: 32)
        .background(.primary.opacity(0.09), in: Capsule())
        .padding(.horizontal, 16)
    }

    private func cards(_ items: [ClipItem]) -> some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 10) {
                    ForEach(items) { item in
                        ClipCard(
                            item: item, imageURL: store.imageURL(for: item), selected: item.id == model.selection,
                            paste: { model.onPaste(item, $0) }, delete: { store.delete(item.id) })
                            .id(item.id)
                            .onHover { if $0 { model.selection = item.id } }
                    }
                }
                .padding(.horizontal, 16)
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
    }
}

private struct ForcedDark: ViewModifier {
    let active: Bool
    @Environment(\.colorScheme) private var system
    func body(content: Content) -> some View {
        content.environment(\.colorScheme, active ? .dark : system)
    }
}

struct ClipCard: View {
    let item: ClipItem
    let imageURL: URL?
    let selected: Bool
    let paste: (_ asText: Bool) -> Void
    let delete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            preview
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .clipped()
            HStack(spacing: 4) {
                Text(item.sourceApp ?? "Clipboard").lineLimit(1)
                Spacer(minLength: 4)
                Text(item.date, format: .relative(presentation: .named, unitsStyle: .abbreviated)).lineLimit(1)
            }
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .frame(height: 24)
        }
        .frame(width: 168, height: 150)
        .background(.primary.opacity(selected ? 0.16 : 0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(selected ? Color.accentColor : .clear, lineWidth: 2)
        }
        .contentShape(Rectangle())
        .onTapGesture { paste(NSEvent.modifierFlags.contains(.option)) }
        .overlay(alignment: .topTrailing) { if selected { actions } }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder private var preview: some View {
        if let imageURL, let image = Thumbnails.image(at: imageURL) {
            Image(nsImage: image).resizable().aspectRatio(contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .padding([.horizontal, .top], 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if item.kind == .text {
            Text((item.text ?? "").prefix(400).trimmingCharacters(in: .whitespacesAndNewlines))
                .font(.system(size: 12))
                .lineLimit(7)
                .padding(10)
        } else {
            VStack(spacing: 8) {
                if item.kind == .files {
                    Image(nsImage: fileIcon).resizable().frame(width: 52, height: 52)
                } else {
                    Image(systemName: "photo").font(.largeTitle).foregroundStyle(.secondary)
                }
                Text(item.title).font(.system(size: 12)).lineLimit(2).multilineTextAlignment(.center)
            }
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// Icon by extension, so drawing a card never touches the user's file.
    private var fileIcon: NSImage {
        let ext = (item.paths.first.map { $0 as NSString })?.pathExtension ?? ""
        return NSWorkspace.shared.icon(for: UTType(filenameExtension: ext) ?? .data)
    }

    private var actions: some View {
        HStack(spacing: 4) {
            if item.recognizedText?.isEmpty == false {
                action("text.viewfinder", "Paste text only") { paste(true) }
            }
            action("trash", "Delete", delete)
        }
        .padding(7)
    }

    private func action(_ symbol: String, _ help: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(.black.opacity(0.65), in: Circle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}

@MainActor
enum Thumbnails {
    private static let cache = NSCache<NSURL, NSImage>()

    static func image(at url: URL) -> NSImage? {
        if let hit = cache.object(forKey: url as NSURL) { return hit }
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 480,
        ] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else { return nil }
        let result = NSImage(cgImage: image, size: .zero)
        cache.setObject(result, forKey: url as NSURL)
        return result
    }
}
