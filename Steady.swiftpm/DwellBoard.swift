import SwiftUI

/// Move a soft cursor with a drag, the way a trackpad or a decoder moves a pointer.
/// Hold still on a choice for the dwell time and it is selected. No tap needed.
struct DwellBoard: View {
    let settings: TuningSettings
    let stats: SessionStats

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var cursor: CGPoint?
    @State private var dragOrigin: CGPoint = .zero
    @State private var isDragging = false
    @State private var hovered: Int?
    @State private var locked: Int?
    @State private var dwellStart: Date?
    @State private var dwellTask: Task<Void, Never>?
    @State private var pulse: Int?
    @State private var selectCount = 0

    private let targets = Target.phrases

    var body: some View {
        GeometryReader { geo in
            let rects = Self.layout(count: targets.count, in: geo.size)
            let position = cursor ?? CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)

            ZStack(alignment: .topLeading) {
                ForEach(Array(targets.enumerated()), id: \.element.id) { index, target in
                    TargetTile(
                        target: target,
                        isHovered: hovered == target.id,
                        dwellStart: hovered == target.id ? dwellStart : nil,
                        duration: settings.dwellSeconds,
                        pulsing: pulse == target.id
                    )
                    .frame(width: rects[index].width, height: rects[index].height)
                    .position(x: rects[index].midX, y: rects[index].midY)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(target.label)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { select(target) }
                }

                CursorDot(active: isDragging)
                    .position(position)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .gesture(dragGesture(size: geo.size, rects: rects, current: position))
            .onAppear {
                if cursor == nil { cursor = position }
            }
        }
        .sensoryFeedback(.success, trigger: selectCount)
        .onDisappear { dwellTask?.cancel() }
    }

    // MARK: Gesture

    private func dragGesture(size: CGSize, rects: [CGRect], current: CGPoint) -> some Gesture {
        DragGesture()
            .onChanged { value in
                // The clock starts when the person starts moving, not when the screen opens.
                stats.begin()
                if !isDragging {
                    isDragging = true
                    dragOrigin = current
                }
                let point = clamp(CGPoint(x: dragOrigin.x + value.translation.width,
                                          y: dragOrigin.y + value.translation.height), in: size)
                // Track the finger 1:1 while dragging. No animation on the input path.
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) { cursor = point }
                updateHover(at: point, rects: rects)
            }
            .onEnded { value in
                isDragging = false
                let released = CGPoint(x: dragOrigin.x + value.translation.width,
                                       y: dragOrigin.y + value.translation.height)
                // Momentum: send the cursor where the flick was heading, then settle on a spring.
                let landing = clamp(CGPoint(x: released.x + project(value.velocity.width),
                                            y: released.y + project(value.velocity.height)), in: size)
                withAnimation(settleAnimation) { cursor = landing }
                updateHover(at: landing, rects: rects)
            }
    }

    /// Apple's scroll style projection: where a moving object comes to rest.
    private func project(_ velocity: CGFloat, decelerationRate: CGFloat = 0.998) -> CGFloat {
        (velocity / 1000) * decelerationRate / (1 - decelerationRate)
    }

    private var settleAnimation: Animation {
        reduceMotion
            ? .easeOut(duration: 0.2)
            : .spring(response: settings.springResponse, dampingFraction: settings.springDamping)
    }

    private func clamp(_ p: CGPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: min(max(p.x, 0), size.width), y: min(max(p.y, 0), size.height))
    }

    // MARK: Dwell

    private func updateHover(at point: CGPoint, rects: [CGRect]) {
        let hit = rects.firstIndex(where: { $0.contains(point) }).map { targets[$0].id }

        // After a selection, the cursor must leave that choice before it can select again.
        if hit != locked { locked = nil }
        guard hit != hovered else { return }

        hovered = hit
        dwellTask?.cancel()
        dwellStart = nil

        guard let id = hit, id != locked else { return }
        startDwell(on: id)
    }

    private func startDwell(on id: Int) {
        dwellStart = Date()
        let seconds = settings.dwellSeconds
        dwellTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, hovered == id,
                  let target = targets.first(where: { $0.id == id }) else { return }
            select(target)
        }
    }

    private func select(_ target: Target) {
        dwellTask?.cancel()
        dwellStart = nil
        locked = target.id
        stats.record(target)
        selectCount += 1
        AccessibilityNotification.Announcement("Selected \(target.label)").post()

        guard !reduceMotion else { return }
        withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) { pulse = target.id }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(220))
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { pulse = nil }
        }
    }

    // MARK: Layout

    static func layout(count: Int, in size: CGSize) -> [CGRect] {
        let columns = 2
        let rows = Int(ceil(Double(count) / Double(columns)))
        let gap: CGFloat = 14
        let width = max(0, (size.width - gap * CGFloat(columns - 1)) / CGFloat(columns))
        let height = max(0, (size.height - gap * CGFloat(rows - 1)) / CGFloat(rows))
        return (0..<count).map { i in
            let column = i % columns
            let row = i / columns
            return CGRect(x: CGFloat(column) * (width + gap),
                          y: CGFloat(row) * (height + gap),
                          width: width, height: height)
        }
    }
}

/// The soft cursor. It lifts slightly while you drag, like picking something up.
struct CursorDot: View {
    let active: Bool

    var body: some View {
        Circle()
            .fill(.ultraThinMaterial)
            .overlay(Circle().strokeBorder(Color.accentColor, lineWidth: 3))
            .frame(width: 30, height: 30)
            .shadow(color: .black.opacity(0.18), radius: active ? 10 : 4, y: active ? 6 : 2)
            .scaleEffect(active ? 1.18 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: active)
    }
}
