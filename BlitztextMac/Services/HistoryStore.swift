import Foundation
import Observation

struct HistoryEntry: Identifiable, Codable, Equatable {
    let id: UUID
    let date: Date
    let workflowType: WorkflowType
    let text: String
}

@Observable
@MainActor
final class HistoryStore {
    private static let maxEntries = 50

    private(set) var entries: [HistoryEntry] = []

    private static var historyURL: URL {
        AppSupportPaths.appSupportDirectoryURL.appendingPathComponent("history.json")
    }

    init() {
        entries = Self.load()
    }

    func add(text: String, workflowType: WorkflowType) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let entry = HistoryEntry(id: UUID(), date: Date(), workflowType: workflowType, text: trimmed)
        entries.insert(entry, at: 0)
        if entries.count > Self.maxEntries {
            entries.removeLast(entries.count - Self.maxEntries)
        }
        save()
    }

    func delete(_ entry: HistoryEntry) {
        entries.removeAll { $0.id == entry.id }
        save()
    }

    func clear() {
        entries.removeAll()
        save()
    }

    // Verlauf ist Komfort, kein kritischer Pfad: Speicherfehler duerfen
    // niemals ein Diktat blockieren, deshalb keine Fehlerweitergabe.
    private func save() {
        do {
            try AppSupportPaths.ensureAppSupportDirectoryExists()
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(entries)
            try data.write(to: Self.historyURL, options: [.atomic])
        } catch {
            return
        }
    }

    private static func load() -> [HistoryEntry] {
        guard let data = try? Data(contentsOf: historyURL) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([HistoryEntry].self, from: data)) ?? []
    }
}
