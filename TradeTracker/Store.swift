import Foundation
import Observation

enum Outcome: String, Codable, CaseIterable, Identifiable {
    case profit, loss, neutral
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

struct Entry: Codable, Equatable {
    var result: Outcome?
    var amount: Double?
    var note: String = ""
    var isEmpty: Bool { result == nil && amount == nil && note.isEmpty }
}

struct Stats: Equatable {
    var profit = 0, loss = 0, neutral = 0
    var net = 0.0
    var winRate: Int { profit + loss == 0 ? 0 : Int((Double(profit) / Double(profit + loss) * 100).rounded()) }
    var logged: Int { profit + loss + neutral }
}

/// Days are keyed "yyyy-MM-dd" in the user's calendar, same as the web tracker.
@Observable
final class Store {
    private(set) var entries: [String: Entry] = [:]
    private let url: URL

    init(url: URL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("trades.json")) {
        self.url = url
        if let data = try? Data(contentsOf: url),
           let saved = try? JSONDecoder().decode([String: Entry].self, from: data) {
            entries = saved
        }
    }

    func entry(_ key: String) -> Entry { entries[key] ?? Entry() }

    func set(_ key: String, _ entry: Entry) {
        entries[key] = entry.isEmpty ? nil : entry
        do {
            try JSONEncoder().encode(entries).write(to: url, options: .atomic)
        } catch {
            print("Save failed: \(error)")
        }
    }

    func stats(year: Int, month: Int? = nil) -> Stats {
        let prefix = month.map { String(format: "%04d-%02d-", year, $0) } ?? String(format: "%04d-", year)
        var s = Stats()
        for (k, e) in entries where k.hasPrefix(prefix) {
            switch e.result {
            case .profit: s.profit += 1
            case .loss: s.loss += 1
            case .neutral: s.neutral += 1
            case nil: break
            }
            s.net += e.amount ?? 0
        }
        return s
    }

    static func key(_ year: Int, _ month: Int, _ day: Int) -> String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }
}
