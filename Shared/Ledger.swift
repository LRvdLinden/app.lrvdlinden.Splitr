import Foundation

/// Overzicht over alle afgeronde bonnen heen: wie moet je nog betalen, wat is
/// al binnen. Dezelfde persoon op meerdere bonnen wordt op naam samengenomen
/// (zonder verschil in hoofdletters of extra spaties).
struct Ledger {
    struct Entry: Identifiable {
        let bill: Bill
        let participant: Participant
        let cents: Int
        var id: UUID { participant.id }
    }

    struct Person: Identifiable {
        let key: String
        var name: String
        var colorIndex: Int
        var open: [Entry] = []
        var paid: [Entry] = []
        var id: String { key }

        var openCents: Int { open.reduce(0) { $0 + $1.cents } }
        var paidCents: Int { paid.reduce(0) { $0 + $1.cents } }
        var totalCents: Int { openCents + paidCents }
        var billCount: Int { Set((open + paid).map { $0.bill.id }).count }
        /// Oudste nog openstaande bon.
        var oldestOpen: Date? { open.map(\.bill.date).min() }
        var initial: String {
            let t = name.trimmingCharacters(in: .whitespaces)
            return t.isEmpty ? "?" : String(t.prefix(1)).uppercased()
        }
    }

    let people: [Person]
    let finishedBills: [Bill]
    let draftCount: Int

    init(bills: [Bill]) {
        let finished = bills.filter(\.isFinished)
        finishedBills = finished
        draftCount = bills.count - finished.count

        var byKey: [String: Person] = [:]
        var order: [String] = []
        for bill in finished.sorted(by: { $0.date > $1.date }) {
            let shares = bill.shares
            for p in bill.sortedParticipants where !p.isMe {
                let cents = shares[p.id]?.totalCents ?? 0
                guard cents > 0 else { continue }
                let key = Ledger.key(for: p.name)
                if byKey[key] == nil {
                    byKey[key] = Person(key: key, name: p.name.trimmingCharacters(in: .whitespaces), colorIndex: p.colorIndex)
                    order.append(key)
                }
                let entry = Entry(bill: bill, participant: p, cents: cents)
                if p.isPaid { byKey[key]?.paid.append(entry) } else { byKey[key]?.open.append(entry) }
            }
        }
        people = order.compactMap { byKey[$0] }
    }

    static func key(for name: String) -> String {
        name.lowercased()
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
            .folding(options: [.diacriticInsensitive], locale: nil)
    }

    /// Mensen die nog moeten betalen, hoogste bedrag eerst.
    var debtors: [Person] {
        people.filter { $0.openCents > 0 }.sorted { $0.openCents > $1.openCents }
    }

    var openCents: Int { people.reduce(0) { $0 + $1.openCents } }
    var receivedCents: Int { people.reduce(0) { $0 + $1.paidCents } }
    /// Alles wat je voor anderen hebt voorgeschoten.
    var advancedCents: Int { openCents + receivedCents }
    var receivedFraction: Double { advancedCents == 0 ? 0 : Double(receivedCents) / Double(advancedCents) }
    var openBillCount: Int { finishedBills.filter { $0.outstandingCents > 0 }.count }

    func person(_ key: String) -> Person? { people.first { $0.key == key } }

    /// Hele dagen sinds een datum (minimaal 0).
    static func daysSince(_ date: Date, now: Date = .now) -> Int {
        max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: date),
                                               to: Calendar.current.startOfDay(for: now)).day ?? 0)
    }
}
