import SwiftUI

enum MainWindowSection: String, CaseIterable, Identifiable {
    case history
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .history: return "Verlauf"
        case .settings: return "Einstellungen"
        }
    }

    var icon: String {
        switch self {
        case .history: return "clock.arrow.circlepath"
        case .settings: return "gearshape"
        }
    }
}

struct MainWindowView: View {
    @Bindable var appState: AppState
    @State private var section: MainWindowSection? = .history

    var body: some View {
        NavigationSplitView {
            List(selection: $section) {
                Section {
                    ForEach(MainWindowSection.allCases) { item in
                        Label(item.title, systemImage: item.icon)
                            .tag(item)
                    }
                } header: {
                    Text("YasarTalks")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.primary)
                        .padding(.bottom, 8)
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 170, ideal: 190, max: 240)
        } detail: {
            switch section ?? .history {
            case .history:
                HistoryView(appState: appState)
            case .settings:
                SettingsContentView(appState: appState)
                    .frame(maxWidth: 600)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .preferredColorScheme(.dark)
        .frame(minWidth: 780, minHeight: 520)
    }
}
