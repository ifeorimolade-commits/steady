import SwiftUI
import Observation

/// One choice on the board. Kept to short, high value phrases, like a basic communication board.
struct Target: Identifiable, Equatable {
    let id: Int
    let label: String
    let symbol: String

    static let phrases: [Target] = [
        Target(id: 0, label: "Yes", symbol: "hand.thumbsup.fill"),
        Target(id: 1, label: "No", symbol: "hand.thumbsdown.fill"),
        Target(id: 2, label: "Water", symbol: "drop.fill"),
        Target(id: 3, label: "Music", symbol: "music.note"),
        Target(id: 4, label: "Call", symbol: "phone.fill"),
        Target(id: 5, label: "Rest", symbol: "moon.fill")
    ]
}

/// Two input methods used in assistive tech.
/// Dwell: move a cursor and hold still to select (no click needed).
/// Scan: the app steps through choices and one tap selects (a single switch).
enum InputMode: String, CaseIterable, Identifiable {
    case dwell = "Drag + Dwell"
    case scan = "Switch Scan"

    var id: String { rawValue }

    var hint: String {
        switch self {
        case .dwell: return "Drag anywhere to move the cursor. Hold still on a choice to select it."
        case .scan: return "Choices light up one at a time. Tap anywhere when yours is lit."
        }
    }
}

/// Everything a tester can tune. Small changes here change how fast people can select.
@Observable
final class TuningSettings {
    var springResponse: Double = 0.35
    var springDamping: Double = 0.85
    var dwellSeconds: Double = 0.9
    var scanInterval: Double = 1.1
}

/// Measures every selection so changes can be compared with numbers, not gut feel.
@Observable
final class SessionStats {
    private(set) var times: [TimeInterval] = []
    private(set) var recent: [String] = []
    /// When the current attempt started. Nil while nobody is trying,
    /// so time spent idle (or reading this screen) never counts as a slow selection.
    private var attemptStart: Date?

    var count: Int { times.count }

    var average: TimeInterval? {
        guard !times.isEmpty else { return nil }
        return times.reduce(0, +) / Double(times.count)
    }

    var median: TimeInterval? {
        guard !times.isEmpty else { return nil }
        let sorted = times.sorted()
        let mid = sorted.count / 2
        return sorted.count % 2 == 0 ? (sorted[mid - 1] + sorted[mid]) / 2 : sorted[mid]
    }

    /// Start timing if an attempt isn't already running. Safe to call on every drag event.
    func begin() {
        if attemptStart == nil { attemptStart = Date() }
    }

    /// Start a fresh attempt now (used by scanning, where the clock starts with the scan).
    func restart() {
        attemptStart = Date()
    }

    func record(_ target: Target) {
        if let start = attemptStart {
            times.append(Date().timeIntervalSince(start))
        }
        recent.insert(target.label, at: 0)
        if recent.count > 5 { recent.removeLast() }
        attemptStart = nil
    }

    func reset() {
        times = []
        recent = []
        attemptStart = nil
    }
}
