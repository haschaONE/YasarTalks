import SwiftUI

/// Schwebende Aufnahme-Anzeige am unteren Bildschirmrand, minimalistisch
/// schwarz-weiss. Liest den Live-Pegel direkt vom aktiven Workflow.
struct FlowBarView: View {
    @Bindable var appState: AppState

    private var isRecording: Bool {
        appState.activeWorkflow?.isRecording ?? false
    }

    private var audioLevel: Float {
        appState.activeWorkflow?.audioLevel ?? 0
    }

    var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(.white)
                .frame(width: 5, height: 5)
                .opacity(isRecording ? 0.9 : 0.35)

            WaveformView(
                audioLevel: audioLevel,
                isRecording: isRecording,
                accentColor: .white,
                maxBarHeight: 18,
                barWidth: 2,
                barSpacing: 1.6
            )
            .frame(width: 104)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(.black.opacity(0.8))
                .overlay(
                    Capsule().strokeBorder(.white.opacity(0.1), lineWidth: 0.5)
                )
        )
        .fixedSize()
    }
}
