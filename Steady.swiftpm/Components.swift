import SwiftUI

/// A large choice tile. While the cursor dwells on it, a ring fills to show how close the selection is.
struct TargetTile: View {
    let target: Target
    let isHovered: Bool
    let dwellStart: Date?
    let duration: Double
    let pulsing: Bool

    private let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)

    var body: some View {
        shape
            .fill(isHovered ? Color.accentColor.opacity(0.18) : Color(.secondarySystemBackground))
            .overlay {
                VStack(spacing: 10) {
                    Image(systemName: target.symbol)
                        .font(.system(size: 34, weight: .semibold))
                    Text(target.label)
                        .font(.title3.weight(.semibold))
                }
                .foregroundStyle(isHovered ? Color.accentColor : Color.primary)
            }
            .overlay {
                TimelineView(.animation(minimumInterval: nil, paused: dwellStart == nil)) { context in
                    let progress = dwellStart.map { min(1, context.date.timeIntervalSince($0) / duration) } ?? 0
                    shape
                        .trim(from: 0, to: progress)
                        .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                }
            }
            .scaleEffect(pulsing ? 1.06 : (isHovered ? 1.02 : 1))
            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isHovered)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: pulsing)
    }
}

/// Live numbers for the session, so a tuning change can be judged by speed, not feel.
struct StatsBar: View {
    let stats: SessionStats

    var body: some View {
        HStack(spacing: 0) {
            stat("Selections", "\(stats.count)")
            Divider().frame(height: 32)
            stat("Average", stats.average.map { String(format: "%.1fs", $0) } ?? "–")
            Divider().frame(height: 32)
            stat("Median", stats.median.map { String(format: "%.1fs", $0) } ?? "–")
            Divider().frame(height: 32)
            stat("Last", stats.recent.first ?? "–")
        }
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

/// The tuning panel: spring, dwell and scan values a tester can change mid session.
struct TuningSheet: View {
    @Bindable var settings: TuningSettings
    let stats: SessionStats
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledSlider(title: "Response", value: $settings.springResponse, range: 0.15...0.8, format: "%.2fs")
                    LabeledSlider(title: "Damping", value: $settings.springDamping, range: 0.4...1.0, format: "%.2f")
                } header: {
                    Text("Cursor spring")
                } footer: {
                    Text("Lower damping adds bounce. Try a few values and watch the average time.")
                }
                Section("Selection") {
                    LabeledSlider(title: "Dwell time", value: $settings.dwellSeconds, range: 0.4...2.0, format: "%.1fs")
                    LabeledSlider(title: "Scan step", value: $settings.scanInterval, range: 0.5...2.5, format: "%.1fs")
                }
                Section {
                    Button("Reset session stats", role: .destructive) { stats.reset() }
                }
            }
            .navigationTitle("Tune")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct LabeledSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let format: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                Spacer()
                Text(String(format: format, value))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Slider(value: $value, in: range)
                .accessibilityLabel(title)
                .accessibilityValue(String(format: format, value))
        }
    }
}
