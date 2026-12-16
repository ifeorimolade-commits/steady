import SwiftUI

struct ContentView: View {
    @State private var mode: InputMode = .dwell
    @State private var settings = TuningSettings()
    @State private var stats = SessionStats()
    @State private var showTuning = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Picker("Input mode", selection: $mode) {
                    ForEach(InputMode.allCases) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.segmented)

                Text(mode.hint)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Group {
                    switch mode {
                    case .dwell:
                        DwellBoard(settings: settings, stats: stats)
                    case .scan:
                        ScanBoard(settings: settings, stats: stats)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                StatsBar(stats: stats)
            }
            .padding()
            .navigationTitle("Steady")
            .toolbar {
                Button {
                    showTuning = true
                } label: {
                    Label("Tune", systemImage: "slider.horizontal.3")
                }
            }
            .sheet(isPresented: $showTuning) {
                TuningSheet(settings: settings, stats: stats)
                    .presentationDetents([.medium, .large])
            }
            .onChange(of: mode) {
                stats.reset()
                if mode == .scan { stats.restart() }
            }
        }
    }
}

#Preview {
    ContentView()
}
