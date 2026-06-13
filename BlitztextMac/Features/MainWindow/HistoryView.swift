import SwiftUI

struct HistoryView: View {
    @Bindable var appState: AppState
    @State private var copiedEntryID: UUID?
    @State private var showClearConfirmation = false

    private var groupedEntries: [(day: Date, entries: [HistoryEntry])] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: appState.historyStore.entries) {
            calendar.startOfDay(for: $0.date)
        }
        return groups.keys.sorted(by: >).map { day in
            (day, (groups[day] ?? []).sorted { $0.date > $1.date })
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header

                if appState.historyStore.entries.isEmpty {
                    emptyState
                } else {
                    ForEach(groupedEntries, id: \.day) { group in
                        daySection(group)
                    }
                }
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 28)
            .frame(maxWidth: 720, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Verlauf")
                    .font(.system(size: 24, weight: .bold))
                Text(subtitleText)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if !appState.historyStore.entries.isEmpty {
                Button(role: .destructive) {
                    showClearConfirmation = true
                } label: {
                    Label("Alle löschen", systemImage: "trash")
                        .font(.system(size: 11, weight: .medium))
                }
                .confirmationDialog(
                    "Gesamten Verlauf löschen?",
                    isPresented: $showClearConfirmation
                ) {
                    Button("Alle \(appState.historyStore.entries.count) Einträge löschen", role: .destructive) {
                        appState.historyStore.clear()
                    }
                    Button("Abbrechen", role: .cancel) {}
                } message: {
                    Text("Das kann nicht rückgängig gemacht werden.")
                }
            }
        }
    }

    private var subtitleText: String {
        let count = appState.historyStore.entries.count
        let words = appState.historyStore.entries
            .map { $0.text.split(whereSeparator: \.isWhitespace).count }
            .reduce(0, +)
        return "\(count) Diktate · \(words) Wörter · maximal die letzten 50"
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "mic.badge.xmark")
                .font(.system(size: 36))
                .foregroundStyle(.tertiary)
            Text("Noch keine Diktate")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
            Text("Halte fn + Shift gedrückt und sprich — dein erstes Diktat erscheint hier.")
                .font(.system(size: 12))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 80)
    }

    private func daySection(_ group: (day: Date, entries: [HistoryEntry])) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(dayLabel(for: group.day))
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .kerning(0.6)

            VStack(spacing: 8) {
                ForEach(group.entries) { entry in
                    HistoryEntryRow(
                        entry: entry,
                        workflowName: appState.displayName(for: entry.workflowType),
                        isCopied: copiedEntryID == entry.id,
                        onCopy: { copy(entry) },
                        onDelete: { appState.historyStore.delete(entry) }
                    )
                }
            }
        }
    }

    private func dayLabel(for day: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return "Heute" }
        if calendar.isDateInYesterday(day) { return "Gestern" }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    private func copy(_ entry: HistoryEntry) {
        appState.copyToClipboard(entry.text)
        copiedEntryID = entry.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            if copiedEntryID == entry.id {
                copiedEntryID = nil
            }
        }
    }
}

private struct HistoryEntryRow: View {
    let entry: HistoryEntry
    let workflowName: String
    let isCopied: Bool
    let onCopy: () -> Void
    let onDelete: () -> Void

    @State private var isHovering = false
    @State private var isExpanded = false

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Text(entry.date.formatted(.dateTime.hour().minute()))
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 44, alignment: .leading)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 6) {
                Text(entry.text)
                    .font(.system(size: 13))
                    .foregroundStyle(.primary)
                    .lineLimit(isExpanded ? nil : 4)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 8) {
                    Label(workflowName, systemImage: entry.workflowType.icon)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.tertiary)

                    if needsExpansion {
                        Button(isExpanded ? "Weniger" : "Mehr anzeigen") {
                            withAnimation(.easeOut(duration: 0.15)) {
                                isExpanded.toggle()
                            }
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                    }
                }
            }

            HStack(spacing: 6) {
                Button(action: onCopy) {
                    Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 12))
                        .foregroundStyle(isCopied ? .green : .secondary)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .help("In Zwischenablage kopieren")

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .help("Eintrag löschen")
            }
            .opacity(isHovering ? 1 : 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(isHovering ? 1.0 : 0.6))
        )
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) {
                isHovering = hovering
            }
        }
    }

    private var needsExpansion: Bool {
        entry.text.count > 280
    }
}
