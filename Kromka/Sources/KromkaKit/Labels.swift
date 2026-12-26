import SwiftUI

extension Edge {
    var title: String {
        switch self {
        case .left: return "Left edge"
        case .right: return "Right edge"
        case .top: return "Top edge"
        case .bottom: return "Bottom edge"
        }
    }

    /// Where it is, for a short mark in the list.
    var place: String {
        switch self {
        case .left: return "left"
        case .right: return "right"
        case .top: return "top"
        case .bottom: return "bottom"
        }
    }

    var hint: String {
        isVertical ? "Put two fingers at the edge and slide up or down" : "Put two fingers at the edge and slide left or right"
    }
}

extension EdgeAction {
    var title: String {
        switch self {
        case .volume: return "Volume"
        case .brightness: return "Display brightness"
        case .keyboard: return "Keyboard backlight"
        case .microphone: return "Microphone"
        case .tracks: return "Switch tracks"
        case .tabs: return "Switch tabs"
        case .none: return "Nothing"
        }
    }

    var symbol: String {
        switch self {
        case .volume: return "speaker.wave.2.fill"
        case .brightness: return "sun.max.fill"
        case .keyboard: return "keyboard.fill"
        case .microphone: return "mic.fill"
        case .tracks: return "forward.fill"
        case .tabs: return "square.on.square"
        case .none: return "circle.slash"
        }
    }

    /// The symbol for one step, which depends on the direction.
    public func symbol(forward: Bool) -> String {
        switch self {
        case .tracks: return forward ? "forward.fill" : "backward.fill"
        case .tabs: return forward ? "arrow.right.square.fill" : "arrow.left.square.fill"
        default: return symbol
        }
    }

    var tint: Color {
        switch self {
        case .volume: return .blue
        case .brightness: return .orange
        case .keyboard: return .purple
        case .microphone: return .red
        case .tracks: return .green
        case .tabs: return .teal
        case .none: return .gray
        }
    }
}
