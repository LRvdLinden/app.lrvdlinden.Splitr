import Foundation
import SwiftData

/// Hoe de fooi wordt bepaald.
enum TipMode: String, CaseIterable, Identifiable, Codable {
    case none, percent, total
    var id: String { rawValue }
}

/// Eén gedeelde rekening (één bon). Alle velden hebben een standaardwaarde
/// en relaties zijn optioneel: dat is een eis van CloudKit-sync.
@Model
final class Bill {
    var id: UUID = UUID()
    var title: String = ""
    var date: Date = Date.now
    var createdAt: Date = Date.now
    var tipModeRaw: String = TipMode.none.rawValue
    var tipPercent: Double = 10
    /// Bij `TipMode.total`: het bedrag dat in totaal is afgerekend, in centen.
    var paidTotalCents: Int = 0
    /// Het totaal zoals het op de bon staat (0 = onbekend), in centen.
    var receiptTotalCents: Int = 0
    var payLink: String = ""
    var isFinished: Bool = false
    var reminderDays: Int = 0
    @Attribute(.externalStorage) var receiptImage: Data?

    @Relationship(deleteRule: .cascade, inverse: \BillItem.bill) var items: [BillItem]? = []
    @Relationship(deleteRule: .cascade, inverse: \Participant.bill) var participants: [Participant]? = []

    init(title: String = "", date: Date = .now) {
        self.id = UUID()
        self.title = title
        self.date = date
        self.createdAt = .now
    }

    var tipMode: TipMode {
        get { TipMode(rawValue: tipModeRaw) ?? .none }
        set { tipModeRaw = newValue.rawValue }
    }

    var sortedItems: [BillItem] {
        (items ?? []).sorted { ($0.sortOrder, $0.createdAt) < ($1.sortOrder, $1.createdAt) }
    }

    var sortedParticipants: [Participant] {
        (participants ?? []).sorted { ($0.sortOrder, $0.createdAt) < ($1.sortOrder, $1.createdAt) }
    }

    /// Som van alle regels, in centen.
    var itemsTotalCents: Int { (items ?? []).reduce(0) { $0 + $1.priceCents } }

    /// Fooi in centen volgens de gekozen manier.
    var tipCents: Int {
        switch tipMode {
        case .none: return 0
        case .percent: return Int((Double(itemsTotalCents) * tipPercent / 100).rounded())
        case .total: return max(0, paidTotalCents - itemsTotalCents)
        }
    }

    var grandTotalCents: Int { itemsTotalCents + tipCents }

    /// Verdeling per deelnemer, op basis van de huidige toewijzing.
    var shares: [UUID: SplitShare] {
        SplitMath.compute(
            items: sortedItems.map { SplitMath.Line(cents: $0.priceCents, assigned: $0.assignedIDs) },
            people: sortedParticipants.map(\.id),
            tipCents: tipCents
        )
    }

    /// Regels waar nog niemand aan gekoppeld is.
    var unassignedItems: [BillItem] { sortedItems.filter { $0.assignedIDs.isEmpty } }

    /// Wat er nog openstaat bij anderen (niet "ik", nog niet betaald), in centen.
    var outstandingCents: Int {
        let s = shares
        return sortedParticipants
            .filter { !$0.isMe && !$0.isPaid }
            .reduce(0) { $0 + (s[$1.id]?.totalCents ?? 0) }
    }

    var displayTitle: String {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? String(localized: "Receipt") : t
    }
}

/// Eén regel van de bon.
@Model
final class BillItem {
    var id: UUID = UUID()
    var name: String = ""
    /// Regelprijs (aantal × stukprijs), in centen; mag negatief zijn (korting).
    var priceCents: Int = 0
    var quantity: Int = 1
    var sortOrder: Int = 0
    var createdAt: Date = Date.now
    /// Komma-gescheiden UUID's van deelnemers die dit hadden.
    var assignedRaw: String = ""
    var bill: Bill?

    init(name: String, priceCents: Int, quantity: Int = 1, sortOrder: Int = 0) {
        self.id = UUID()
        self.name = name
        self.priceCents = priceCents
        self.quantity = quantity
        self.sortOrder = sortOrder
        self.createdAt = .now
    }

    var assignedIDs: [UUID] {
        get { assignedRaw.split(separator: ",").compactMap { UUID(uuidString: String($0)) } }
        set { assignedRaw = newValue.map(\.uuidString).joined(separator: ",") }
    }

    func isAssigned(to id: UUID) -> Bool { assignedIDs.contains(id) }

    func toggle(_ id: UUID) {
        var ids = assignedIDs
        if let i = ids.firstIndex(of: id) { ids.remove(at: i) } else { ids.append(id) }
        assignedIDs = ids
    }
}

/// Iemand die meebetaalt.
@Model
final class Participant {
    var id: UUID = UUID()
    var name: String = ""
    var colorIndex: Int = 0
    var isMe: Bool = false
    var isPaid: Bool = false
    var paidAt: Date?
    var sortOrder: Int = 0
    var createdAt: Date = Date.now
    /// Eigen Tikkie- of betaallink voor alleen deze persoon (build 3).
    var payLink: String = ""
    var bill: Bill?

    init(name: String, colorIndex: Int, isMe: Bool = false, sortOrder: Int = 0) {
        self.id = UUID()
        self.name = name
        self.colorIndex = colorIndex
        self.isMe = isMe
        self.sortOrder = sortOrder
        self.createdAt = .now
    }

    var initial: String {
        let t = name.trimmingCharacters(in: .whitespaces)
        return t.isEmpty ? "?" : String(t.prefix(1)).uppercased()
    }

    /// De eigen link van deze persoon, anders de link van de bon.
    var effectivePayLink: String {
        let own = payLink.trimmingCharacters(in: .whitespacesAndNewlines)
        if !own.isEmpty { return own }
        return (bill?.payLink ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var hasOwnPayLink: Bool { !payLink.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    func setPaid(_ paid: Bool) {
        isPaid = paid
        paidAt = paid ? .now : nil
    }
}
