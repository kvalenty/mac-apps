import AppKit
import SwiftUI

/// The level shown next to the screen edge that matches the trackpad edge.
@MainActor
public final class LevelModel: ObservableObject {
    @Published public var edge = Edge.right
    @Published public var action = EdgeAction.volume
    /// nil for stepwise actions and unavailable hardware.
    @Published public var level: Float?
    /// Direction of a stepwise action.
    @Published public var forward = true
    @Published public var note = ""
    /// Replaces the note when the player has reported its new track.
    @Published public var track: Track?
    @Published public var visible = false
    public init() {}
}

public struct LevelView: View {
    @ObservedObject var model: LevelModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(model: LevelModel) { self.model = model }

    static func size(_ edge: Edge) -> CGSize {
        edge.isVertical ? CGSize(width: 58, height: 230) : CGSize(width: 290, height: 52)
    }

    /// The window for an edge, or nil when it is already there. `shownAt` is nil while the overlay is hidden.
    public static func frame(for edge: Edge, shownAt: Edge?, in area: CGRect) -> CGRect? {
        if edge == shownAt { return nil }
        let size = size(edge)
        let gap: CGFloat = 14
        let x = edge == .left ? area.minX + gap : edge == .right ? area.maxX - size.width - gap : area.midX - size.width / 2
        let y = edge == .top ? area.maxY - size.height - gap : edge == .bottom ? area.minY + gap : area.midY - size.height / 2
        return CGRect(origin: CGPoint(x: x, y: y), size: size)
    }

    public var body: some View {
        let size = Self.size(model.edge)
        let hidden: CGFloat = model.visible || reduceMotion ? 0 : 24
        card
            .offset(
                x: model.edge == .left ? -hidden : model.edge == .right ? hidden : 0,
                y: model.edge == .top ? -hidden : model.edge == .bottom ? hidden : 0)
            .opacity(model.visible ? 1 : 0)
            .animation(.easeOut(duration: 0.2), value: model.visible)
            .frame(width: size.width, height: size.height)
    }

    /// The glass itself. Without a bar at a horizontal edge it is only as wide as its content.
    @ViewBuilder public var card: some View {
        let size = Self.size(model.edge)
        let compact = !model.edge.isVertical && model.level == nil
        let layout = model.edge.isVertical ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: compact ? 10 : 14))
        let content = layout {
            if !model.edge.isVertical { icon }
            if let level = model.level {
                bar(CGFloat(level))
                if model.edge.isVertical { icon }
                Text("\(Int((level * 100).rounded()))").font(.callout.bold()).monospacedDigit().frame(width: 32)
            } else {
                if model.edge.isVertical { icon } else {
                    text
                }
            }
        }
        Group {
            if compact {
                // The minimum keeps the width the same for the next and the previous step.
                FittedWidth(range: 165...size.width) { content.padding(.horizontal, 16) }.frame(height: size.height)
            } else {
                content.padding(16).frame(width: size.width, height: size.height)
            }
        }
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(verbatim: model.track?.title ?? model.note).font(.callout)
            if let artist = model.track?.artist, !artist.isEmpty {
                Text(verbatim: artist).font(.caption).foregroundStyle(.secondary)
            }
        }
        .lineLimit(1)
    }

    private var icon: some View {
        Image(systemName: model.level == 0 && model.action == .volume ? "speaker.slash.fill" : model.action.symbol(forward: model.forward))
            .foregroundStyle(model.action.tint)
            .font(.system(size: 17))
            .frame(width: 24, height: 22)
    }

    private func bar(_ level: CGFloat) -> some View {
        GeometryReader { space in
            let vertical = model.edge.isVertical
            // Glass fades fills: 0.4 here looks like 0.12 on a plain material.
            Capsule().fill(.primary.opacity(0.4))
                .overlay(alignment: vertical ? .bottom : .leading) {
                    Rectangle().fill(model.action.tint)
                        .frame(width: vertical ? nil : space.size.width * level, height: vertical ? space.size.height * level : nil)
                }
                .clipShape(Capsule())
        }
        .frame(width: model.edge.isVertical ? 10 : nil, height: model.edge.isVertical ? nil : 10)
    }
}

/// As wide as its content within a range; content that needs more is shortened.
private struct FittedWidth: Layout {
    let range: ClosedRange<CGFloat>

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let content = subviews.first else { return .zero }
        let ideal = content.sizeThatFits(.unspecified)
        return CGSize(width: min(max(ideal.width, range.lowerBound), range.upperBound), height: ideal.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: ProposedViewSize(bounds.size))
    }
}

@MainActor
final class LevelOverlay {
    private let model = LevelModel()
    private let panel: NSPanel
    private var hideTask: Task<Void, Never>?
    private var titleShownAt: TimeInterval?

    init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .screenSaver
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.contentView = NSHostingView(rootView: LevelView(model: model))
    }

    func show(_ action: EdgeAction, at edge: Edge, level: Float?, forward: Bool, note: String, track: Track?) {
        hideTask?.cancel()
        let shownAt = model.visible ? model.edge : nil
        model.edge = edge
        model.action = action
        model.level = level
        model.forward = forward
        model.note = note
        model.track = track
        titleShownAt = track == nil ? nil : ProcessInfo.processInfo.systemUptime
        if let area = NSScreen.main?.visibleFrame, let frame = LevelView.frame(for: edge, shownAt: shownAt, in: area) {
            panel.setFrame(frame, display: true)
            // Applies the new edge now; otherwise the glass moves over from the previous edge during the slide.
            panel.contentView?.layoutSubtreeIfNeeded()
            panel.orderFrontRegardless()
        }
        model.visible = true
    }

    func hideSoon() {
        hideTask?.cancel()
        let delay = Track.hideDelay(titleShownAt: titleShownAt, now: ProcessInfo.processInfo.systemUptime)
        hideTask = Task {
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            model.visible = false
            try? await Task.sleep(for: .seconds(0.25))
            guard !Task.isCancelled else { return }
            panel.orderOut(nil)
            // The title is kept only while it is shown.
            model.track = nil
            titleShownAt = nil
        }
    }
}
