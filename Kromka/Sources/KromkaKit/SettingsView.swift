import SwiftUI

@MainActor
public final class LiveState: ObservableObject {
    @Published public var fingers: [CGPoint] = []
    @Published public var activeEdge: Edge?
    @Published public var allowed = true
    @Published public var trackpadFound = true
    @Published public var startsAtLogin = false
    var requestAccess: () -> Void = {}
    var toggleLogin: () -> Void = {}
    public init() {}
}

public struct SettingsView: View {
    @ObservedObject var store: PreferencesStore
    @ObservedObject var live: LiveState
    @State private var selected: Edge
    private let frozenAt: Double?

    public init(store: PreferencesStore, live: LiveState, selected: Edge = .right, frozenAt: Double? = nil) {
        self.store = store
        self.live = live
        _selected = State(initialValue: selected)
        self.frozenAt = frozenAt
    }

    public var body: some View {
        VStack(spacing: 18) {
            if !live.trackpadFound {
                notice("No trackpad found, or this version of macOS does not share touch data.", button: nil)
            } else if !live.allowed {
                notice("Without Accessibility access the page under the pointer scrolls along with the gesture, and tracks and tabs cannot be switched.",
                       button: "Allow")
            }
            HStack(alignment: .top, spacing: 24) {
                VStack(spacing: 12) {
                    TrackpadView(
                        preferences: store.value, selected: $selected, fingers: live.fingers,
                        activeEdge: live.activeEdge, frozenAt: frozenAt)
                    Text(selected.hint).font(.callout).foregroundStyle(.secondary)
                }
                edgePanel.frame(width: 290)
            }
            Divider()
            general
        }
        .padding(24)
        .frame(width: 792)
        .onChange(of: live.activeEdge) { _, edge in if let edge { selected = edge } }
    }

    private func notice(_ text: String, button: String?) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            Text(text).fixedSize(horizontal: false, vertical: true)
            Spacer()
            if let button { Button(button) { live.requestAccess() } }
        }
        .padding(12)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
    }

    private var edgePanel: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(selected.title).font(.title3.bold()).padding(.bottom, 4)
            ForEach(EdgeAction.allCases) { action in
                let on = store.value[selected].action == action
                let used = store.value.edges(with: action, except: selected).map(\.place).joined(separator: ", ")
                Button { store.value[selected].action = action } label: {
                    HStack(spacing: 10) {
                        Image(systemName: action.symbol).foregroundStyle(action.tint).frame(width: 22)
                        Text(action.title).lineLimit(1).layoutPriority(1)
                        Spacer(minLength: 4)
                        if !used.isEmpty {
                            Text(used)
                                .font(.caption)
                                .lineLimit(1)
                                .foregroundStyle(action.tint)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(action.tint.opacity(0.16), in: Capsule())
                                .help("Already used: \(used). You can use it here too.")
                        }
                        if on { Image(systemName: "checkmark").font(.caption.bold()) }
                    }
                    .padding(.horizontal, 8)
                    .frame(height: 29)
                    .background(on ? action.tint.opacity(0.16) : .clear, in: RoundedRectangle(cornerRadius: 7))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
            Toggle("Reverse direction", isOn: $store.value[selected].inverted)
                .disabled(store.value[selected].action == .none)
                .padding(.top, 6)
                .padding(.leading, 8)
        }
    }

    private var general: some View {
        HStack(alignment: .top, spacing: 40) {
            VStack(alignment: .leading, spacing: 10) {
                slider("Edge zone width", value: $store.value.strip, in: 5...20, label: "\(Int(store.value.strip.rounded())) mm")
                slider("Speed", value: $store.value.speed, in: 0.5...2.5, label: "×" + String(format: "%.1f", store.value.speed))
            }
            VStack(alignment: .leading, spacing: 8) {
                Toggle("Gestures on (⌃⌥⌘K)", isOn: $store.value.enabled)
                Toggle("Show level on screen", isOn: $store.value.showLevel)
                Toggle("Trackpad feedback", isOn: $store.value.haptics)
                Toggle("Start at login", isOn: Binding(get: { live.startsAtLogin }, set: { _ in live.toggleLogin() }))
            }
            Spacer(minLength: 0)
        }
    }

    private func slider(_ title: String, value: Binding<Double>, in range: ClosedRange<Double>, label: String) -> some View {
        HStack(spacing: 12) {
            Text(title).frame(width: 140, alignment: .leading)
            Slider(value: value, in: range).frame(width: 170).accessibilityLabel(title)
            Text(label).monospacedDigit().foregroundStyle(.secondary).frame(width: 46, alignment: .leading)
        }
    }
}
