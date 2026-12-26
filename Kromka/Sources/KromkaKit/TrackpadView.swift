import SwiftUI

/// A picture of the trackpad: pick an edge, watch how its gesture goes, or try it for real.
struct TrackpadView: View {
    static let size = CGSize(width: 430, height: 257)

    let preferences: Preferences
    @Binding var selected: Edge
    /// Real fingers in 0...1 with the origin at the bottom left. Replaces the demonstration.
    let fingers: [CGPoint]
    let activeEdge: Edge?
    /// Fixes the animation for reduced motion and for pictures.
    var frozenAt: Double?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var action: EdgeAction { preferences[selected].action }
    /// Strip width on the picture; the trackpad is about 142 mm wide.
    private var strip: CGFloat { preferences.strip / 142 * Self.size.width }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(LinearGradient(colors: [.primary.opacity(0.10), .primary.opacity(0.05)], startPoint: .top, endPoint: .bottom))
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(.primary.opacity(0.18))
            ForEach(Edge.allCases) { edgeButton($0) }
            // One finger just moves the pointer, so the demonstration goes on.
            if fingers.count < 2 {
                if let time = frozenAt ?? (reduceMotion ? 0.75 : nil) {
                    demonstration(at: time)
                } else {
                    TimelineView(.animation(minimumInterval: 1 / 60)) { context in
                        demonstration(at: context.date.timeIntervalSinceReferenceDate)
                    }
                }
            } else {
                realFingers
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .animation(.easeOut(duration: 0.2), value: selected)
        .animation(.easeOut(duration: 0.15), value: activeEdge)
    }

    // MARK: Edges

    private func edgeButton(_ edge: Edge) -> some View {
        let action = preferences[edge].action
        let on = edge == selected || edge == activeEdge
        let long = (edge.isVertical ? Self.size.height : Self.size.width) - 2 * strip - 32
        return Button { selected = edge } label: {
            Capsule()
                .fill(action.tint.opacity(on ? 0.55 : 0.2))
                .shadow(color: action.tint.opacity(edge == activeEdge ? 0.9 : 0), radius: 12)
                .frame(width: edge.isVertical ? strip : long, height: edge.isVertical ? long : strip)
                // The strip can be thin, the clickable area should not be.
                .padding(edge.isVertical ? .horizontal : .vertical, max(0, (34 - strip) / 2))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(edge.title): \(action.title)")
        .accessibilityAddTraits(edge == selected ? .isSelected : [])
        .position(center(of: edge, inset: strip / 2 + 6))
    }

    private func center(of edge: Edge, inset: CGFloat) -> CGPoint {
        switch edge {
        case .left: return CGPoint(x: inset, y: Self.size.height / 2)
        case .right: return CGPoint(x: Self.size.width - inset, y: Self.size.height / 2)
        case .top: return CGPoint(x: Self.size.width / 2, y: inset)
        case .bottom: return CGPoint(x: Self.size.width / 2, y: Self.size.height - inset)
        }
    }

    // MARK: Demonstration

    /// One loop: fingers land, slide forward, slide back, lift.
    private struct Pose {
        var progress: Double
        var opacity: Double

        init(time: Double) {
            let t = time.truncatingRemainder(dividingBy: 3.6)
            func ease(_ x: Double) -> Double {
                let c = min(max(x, 0), 1)
                return c * c * (3 - 2 * c)
            }
            progress = ease((t - 0.4) / 1.1) - ease((t - 1.8) / 1.1)
            opacity = min(ease(t / 0.3), 1 - ease((t - 3.1) / 0.3))
        }
    }

    private func demonstration(at time: Double) -> some View {
        let pose = Pose(time: time)
        let travel = (selected.isVertical ? Self.size.height : Self.size.width) * 0.5
        let along = CGFloat(pose.progress - 0.5) * travel
        let middle = center(of: selected, inset: strip / 2 + 6)
        // Side by side at every edge, the way a relaxed hand lands.
        let inward: CGFloat = selected == .left ? 1 : -1
        let points: [CGPoint] = selected.isVertical
            ? [CGPoint(x: middle.x, y: middle.y - along), CGPoint(x: middle.x + inward * 38, y: middle.y - along - 8)]
            : [CGPoint(x: middle.x + along - 20, y: middle.y), CGPoint(x: middle.x + along + 20, y: middle.y - 3)]
        let level = preferences[selected].inverted ? 1 - pose.progress : pose.progress

        return ZStack {
            arrows(at: middle, travel: travel)
            ForEach(points.indices, id: \.self) { index in
                Circle()
                    .fill(action.tint.gradient)
                    .overlay(Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1.5))
                    .frame(width: 30, height: 30)
                    .shadow(color: action.tint.opacity(0.6), radius: 8)
                    .position(points[index])
            }
            .opacity(pose.opacity)
            result(level: level, forward: time.truncatingRemainder(dividingBy: 3.6) < 1.7)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func arrows(at middle: CGPoint, travel: CGFloat) -> some View {
        let vertical = selected.isVertical
        let reach = travel / 2 + (vertical ? 22 : 44)
        return Group {
            Image(systemName: vertical ? "chevron.up" : "chevron.right")
                .position(x: middle.x + (vertical ? 0 : reach), y: middle.y - (vertical ? reach : 0))
            Image(systemName: vertical ? "chevron.down" : "chevron.left")
                .position(x: middle.x - (vertical ? 0 : reach), y: middle.y + (vertical ? reach : 0))
        }
        .font(.system(size: 13, weight: .bold))
        .foregroundStyle(.white.opacity(0.85))
    }

    /// What the gesture does, in step with the fingers.
    @ViewBuilder private func result(level: Double, forward: Bool) -> some View {
        VStack(spacing: 12) {
            Image(systemName: action.symbol(forward: forward != preferences[selected].inverted))
                .font(.system(size: 34))
                .foregroundStyle(action.tint)
                .frame(height: 40)
            Text(action.title).font(.headline)
            if action.isLevel {
                Capsule().fill(.primary.opacity(0.12))
                    .overlay(alignment: .leading) { Capsule().fill(action.tint).frame(width: 130 * (0.15 + 0.7 * level)) }
                    .frame(width: 130, height: 6)
            }
        }
        .position(x: Self.size.width / 2, y: Self.size.height / 2)
    }

    // MARK: Real fingers

    private var realFingers: some View {
        ZStack {
            ForEach(fingers.indices, id: \.self) { index in
                Circle()
                    .fill((activeEdge.map { preferences[$0].action.tint } ?? .primary).opacity(0.35))
                    .overlay(Circle().strokeBorder(.primary.opacity(0.6), lineWidth: 1.5))
                    .frame(width: 30, height: 30)
                    .position(x: fingers[index].x * Self.size.width, y: (1 - fingers[index].y) * Self.size.height)
            }
            Text(activeEdge.map { "\($0.title): got it" } ?? "These are your fingers. Try the gesture at an edge")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .allowsHitTesting(false)
        .transaction { $0.animation = nil }
    }
}
