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
    public var card: some View {
        let size = Self.size(model.edge)
        let compact = !model.edge.isVertical && model.level == nil
        let layout = model.edge.isVertical ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: compact ? 10 : 14))
        return layout {
            if !model.edge.isVertical { icon }
            if let level = model.level {
                bar(CGFloat(level))
                if model.edge.isVertical { icon }
                Text("\(Int((level * 100).rounded()))").font(.callout.bold()).monospacedDigit().frame(width: 32)
            } else {
                if model.edge.isVertical { icon } else {
                    Text(model.note).font(.callout).lineLimit(1)
                }
            }
        }
        .padding(16)
        .frame(width: compact ? nil : size.width, height: size.height)
        // The minimum keeps the width the same for the next and the previous step.
        .frame(minWidth: compact ? 165 : nil)
        .fixedSize(horizontal: compact, vertical: false)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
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

@MainActor
final class LevelOverlay {
    private let model = LevelModel()
    private let panel: NSPanel
    private var hideTask: Task<Void, Never>?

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

    func show(_ action: EdgeAction, at edge: Edge, level: Float?, forward: Bool, note: String) {
        hideTask?.cancel()
        model.edge = edge
        model.action = action
        model.level = level
        model.forward = forward
        model.note = note
        if !model.visible, let area = NSScreen.main?.visibleFrame {
            let size = LevelView.size(edge)
            let gap: CGFloat = 14
            let x = edge == .left ? area.minX + gap : edge == .right ? area.maxX - size.width - gap : area.midX - size.width / 2
            let y = edge == .top ? area.maxY - size.height - gap : edge == .bottom ? area.minY + gap : area.midY - size.height / 2
            panel.setFrame(CGRect(origin: CGPoint(x: x, y: y), size: size), display: true)
            // Applies the new edge now; otherwise the glass moves over from the previous edge during the slide.
            panel.contentView?.layoutSubtreeIfNeeded()
            panel.orderFrontRegardless()
        }
        model.visible = true
    }

    func hideSoon() {
        hideTask?.cancel()
        hideTask = Task {
            try? await Task.sleep(for: .seconds(0.8))
            guard !Task.isCancelled else { return }
            model.visible = false
            try? await Task.sleep(for: .seconds(0.25))
            if !Task.isCancelled { panel.orderOut(nil) }
        }
    }
}
