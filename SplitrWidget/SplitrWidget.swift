import SwiftData
import SwiftUI
import WidgetKit

/// Wat er nog openstaat, voor de widget.
struct OutstandingEntry: TimelineEntry {
    struct Debtor: Identifiable {
        let id = UUID()
        let name: String
        let initial: String
        let colorIndex: Int
        let cents: Int
    }
    let date: Date
    let totalCents: Int
    let debtors: [Debtor]
}

struct OutstandingProvider: TimelineProvider {
    func placeholder(in context: Context) -> OutstandingEntry {
        OutstandingEntry(date: .now, totalCents: 4985, debtors: [
            .init(name: "Sanne", initial: "S", colorIndex: 1, cents: 1810),
            .init(name: "Mark", initial: "M", colorIndex: 2, cents: 3175),
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (OutstandingEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : load())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<OutstandingEntry>) -> Void) {
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now
        completion(Timeline(entries: [load()], policy: .after(next)))
    }

    @MainActor
    private func loadOnMain() -> OutstandingEntry {
        let container = SplitrStore.makeContainer(.widget)
        let bills = (try? container.mainContext.fetch(FetchDescriptor<Bill>(
            predicate: #Predicate { $0.isFinished }))) ?? []
        var debtors: [OutstandingEntry.Debtor] = []
        for bill in bills {
            let shares = bill.shares
            for p in bill.sortedParticipants where !p.isMe && !p.isPaid {
                let cents = shares[p.id]?.totalCents ?? 0
                guard cents > 0 else { continue }
                debtors.append(.init(name: p.name, initial: p.initial, colorIndex: p.colorIndex, cents: cents))
            }
        }
        // Zelfde persoon over meerdere bonnen samenvoegen.
        var merged: [String: OutstandingEntry.Debtor] = [:]
        for d in debtors {
            let key = d.name.lowercased()
            if let e = merged[key] {
                merged[key] = .init(name: e.name, initial: e.initial, colorIndex: e.colorIndex, cents: e.cents + d.cents)
            } else {
                merged[key] = d
            }
        }
        let list = merged.values.sorted { $0.cents > $1.cents }
        return OutstandingEntry(date: .now, totalCents: list.reduce(0) { $0 + $1.cents }, debtors: list)
    }

    private func load() -> OutstandingEntry {
        if Thread.isMainThread {
            return MainActor.assumeIsolated { loadOnMain() }
        }
        return DispatchQueue.main.sync { MainActor.assumeIsolated { loadOnMain() } }
    }
}

struct OutstandingWidgetView: View {
    let entry: OutstandingEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image("WidgetMark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 16, height: 16)
                    .accessibilityHidden(true)
                Text(verbatim: "Splitr")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(SplitrColors.deep)
            }
            if entry.totalCents == 0 {
                Spacer(minLength: 0)
                Text("Everyone has paid")
                    .font(.headline)
                    .foregroundStyle(SplitrColors.deep)
                Spacer(minLength: 0)
            } else {
                Text("Still to receive")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(verbatim: Money.format(entry.totalCents))
                    .font(.system(size: family == .systemSmall ? 26 : 30, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .foregroundStyle(SplitrColors.green)
                Spacer(minLength: 0)
                let rows = family == .systemSmall ? 2 : (family == .systemMedium ? 3 : 8)
                ForEach(entry.debtors.prefix(rows)) { d in
                    HStack(spacing: 6) {
                        Text(verbatim: d.initial)
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(width: 18, height: 18)
                            .background(SplitrColors.person(d.colorIndex), in: Circle())
                        Text(verbatim: d.name).font(.caption).lineLimit(1)
                        Spacer(minLength: 4)
                        Text(verbatim: Money.format(d.cents))
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                    }
                }
            }
        }
        .containerBackground(for: .widget) { Color("WidgetBackground") }
        .widgetURL(URL(string: "splitr://open"))
    }
}

struct OutstandingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "app.lrvdlinden.splitr.outstanding", provider: OutstandingProvider()) { entry in
            OutstandingWidgetView(entry: entry)
        }
        .configurationDisplayName("Still to receive")
        .description("See who still has to pay you.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct SplitrWidgets: WidgetBundle {
    var body: some Widget {
        OutstandingWidget()
    }
}
