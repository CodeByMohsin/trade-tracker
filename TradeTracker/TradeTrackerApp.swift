import SwiftUI

@main
struct TradeTrackerApp: App {
    @State private var store = Store()
    var body: some Scene {
        WindowGroup { ContentView().environment(store) }
    }
}

extension Outcome {
    var color: Color {
        switch self {
        case .profit: Color(red: 0, green: 0.66, blue: 0.38)
        case .loss: Color(red: 0.9, green: 0.28, blue: 0.3)
        case .neutral: .gray
        }
    }
}

func money(_ v: Double) -> String {
    let sign = v > 0 ? "+" : v < 0 ? "-" : ""
    return sign + abs(v).formatted(.currency(code: "USD"))
}

struct DayKey: Identifiable { let id: String }

struct ContentView: View {
    @Environment(Store.self) private var store
    @State private var year = Calendar.current.component(.year, from: .now)
    @State private var editing: DayKey?

    private let months = Calendar.current.shortMonthSymbols

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    StatsView(stats: store.stats(year: year))
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 20)], spacing: 20) {
                        ForEach(1...12, id: \.self) { m in
                            MonthView(year: year, month: m, name: months[m - 1]) { editing = DayKey(id: $0) }
                        }
                    }
                    MonthBars(year: year, months: months)
                }
                .padding()
            }
            .navigationTitle("Trade tracker")
            .toolbar {
                ToolbarItemGroup {
                    Button("Previous year", systemImage: "chevron.left") { year -= 1 }
                    Text(String(year)).font(.headline.monospacedDigit())
                    Button("Next year", systemImage: "chevron.right") { year += 1 }
                }
            }
            .sheet(item: $editing) { DayEditor(key: $0.id) }
        }
    }
}

struct StatsView: View {
    let stats: Stats
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], alignment: .leading, spacing: 12) {
            stat("Net result", money(stats.net), stats.net < 0 ? Outcome.loss.color : Outcome.profit.color)
            stat("Win rate", "\(stats.winRate)%")
            stat("Profit days", "\(stats.profit)", Outcome.profit.color)
            stat("Loss days", "\(stats.loss)", Outcome.loss.color)
            stat("Neutral days", "\(stats.neutral)")
            stat("Days logged", "\(stats.logged)")
        }
    }
    private func stat(_ label: String, _ value: String, _ color: Color = .primary) -> some View {
        VStack(alignment: .leading) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2.bold()).foregroundStyle(color).minimumScaleFactor(0.6).lineLimit(1)
        }
    }
}

struct MonthView: View {
    @Environment(Store.self) private var store
    let year: Int, month: Int, name: String
    let open: (String) -> Void

    var body: some View {
        let cal = Calendar.current
        let first = cal.date(from: DateComponents(year: year, month: month, day: 1))!
        let days = cal.range(of: .day, in: .month, for: first)!.count
        let offset = (cal.component(.weekday, from: first) + 5) % 7 // Monday first, as on the web page
        let today = cal.dateComponents([.year, .month, .day], from: .now)

        VStack(alignment: .leading, spacing: 6) {
            Text(name).font(.headline)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                ForEach(["M", "T", "W", "T", "F", "S", "S"].indices, id: \.self) { i in
                    Text(["M", "T", "W", "T", "F", "S", "S"][i]).font(.caption2).foregroundStyle(.secondary)
                }
                ForEach(0..<offset, id: \.self) { _ in Color.clear.frame(height: 1) }
                ForEach(1...days, id: \.self) { d in
                    let key = Store.key(year, month, d)
                    let r = store.entry(key).result
                    let isToday = today.year == year && today.month == month && today.day == d
                    Button { open(key) } label: {
                        Text("\(d)").font(.caption2)
                            .frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                            .background(r?.color ?? Color.secondary.opacity(0.12), in: .rect(cornerRadius: 5))
                            .foregroundStyle(r == nil ? Color.secondary : .white)
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(isToday ? Color.primary : .clear, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(name) \(d)" + (r.map { ", \($0.label)" } ?? ""))
                }
            }
        }
    }
}

struct MonthBars: View {
    @Environment(Store.self) private var store
    let year: Int, months: [String]
    var body: some View {
        let nets = (1...12).map { store.stats(year: year, month: $0).net }
        let maxAbs = max(1, nets.map(abs).max() ?? 1)
        VStack(alignment: .leading, spacing: 6) {
            Text("Net result by month").font(.title3.bold())
            ForEach(0..<12, id: \.self) { i in
                let v = nets[i]
                HStack {
                    Text(months[i]).frame(width: 36, alignment: .leading)
                    GeometryReader { g in
                        let w = g.size.width / 2 * abs(v) / maxAbs
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.secondary.opacity(0.12))
                            Rectangle().fill(v < 0 ? Outcome.loss.color : Outcome.profit.color)
                                .frame(width: w).offset(x: v < 0 ? g.size.width / 2 - w : g.size.width / 2)
                        }
                    }
                    .frame(height: 16)
                    Text(money(v)).font(.caption.monospacedDigit()).frame(width: 90, alignment: .trailing)
                }
                .font(.subheadline)
            }
        }
    }
}

struct DayEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let key: String
    @State private var entry = Entry()

    var body: some View {
        NavigationStack {
            Form {
                Section("Outcome") {
                    HStack {
                        ForEach(Outcome.allCases) { r in
                            Button {
                                entry.result = entry.result == r ? nil : r
                            } label: {
                                Label(r.label, systemImage: entry.result == r ? "checkmark.square.fill" : "square")
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .foregroundStyle(r.color)
                            }
                            .buttonStyle(.bordered)
                            .tint(entry.result == r ? r.color : .secondary)
                        }
                    }
                }
                Section("Amount (P/L, $)") {
                    TextField("e.g. 250 or -120", value: $entry.amount, format: .number)
                        #if os(iOS)
                        .keyboardType(.numbersAndPunctuation)
                        #endif
                        .onChange(of: entry.amount) { _, v in
                            // Same as the web page: an amount picks the result if none is ticked.
                            if entry.result == nil, let v { entry.result = v > 0 ? .profit : v < 0 ? .loss : .neutral }
                        }
                }
                Section("Note") {
                    TextField("Setup, ticker, lesson…", text: $entry.note, axis: .vertical)
                }
                Section {
                    Button("Clear day", role: .destructive) { entry = Entry() }
                }
            }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { store.set(key, entry); dismiss() }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear { entry = store.entry(key) }
        }
        .presentationDetents([.medium, .large])
    }

    private var title: String {
        let p = key.split(separator: "-").compactMap { Int($0) }
        let d = Calendar.current.date(from: DateComponents(year: p[0], month: p[1], day: p[2]))!
        return d.formatted(.dateTime.weekday(.abbreviated).month().day())
    }
}
