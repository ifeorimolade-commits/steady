import SwiftUI

/// Single switch scanning: the highlight steps through choices on its own,
/// and one tap anywhere selects the lit choice. Built for people with one reliable movement.
struct ScanBoard: View {
    let settings: TuningSettings
    let stats: SessionStats

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var index = 0
    @State private var pulse: Int?
    @State private var selectCount = 0

    private let targets = Target.phrases
    private let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 14) {
            ForEach(Array(targets.enumerated()), id: \.element.id) { i, target in
                TargetTile(
                    target: target,
                    isHovered: i == index,
                    dwellStart: nil,
                    duration: 1,
                    pulsing: pulse == target.id
                )
                .frame(height: 120)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(target.label)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { choose(target) }
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .contentShape(Rectangle())
        .onTapGesture { choose(targets[index]) }
        .task(id: settings.scanInterval) { await scan() }
        .onAppear { stats.restart() }
        .sensoryFeedback(.selection, trigger: index)
        .sensoryFeedback(.success, trigger: selectCount)
    }

    @MainActor
    private func scan() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(settings.scanInterval))
            if Task.isCancelled { break }
            withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.85)) {
                index = (index + 1) % targets.count
            }
        }
    }

    private func choose(_ target: Target) {
        stats.record(target)
        selectCount += 1
        AccessibilityNotification.Announcement("Selected \(target.label)").post()

        if !reduceMotion {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) { pulse = target.id }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(220))
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { pulse = nil }
            }
        }
        // Start the next scan from the first choice, so the timing is predictable.
        index = 0
        stats.restart()
    }
}
