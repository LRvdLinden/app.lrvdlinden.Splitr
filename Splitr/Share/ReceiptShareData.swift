import SwiftUI
import UIKit

/// Alles wat de afbeelding en de PDF nodig hebben, losgemaakt van SwiftData,
/// zodat het tekenen niets meer aan het model hoeft te vragen.
struct ReceiptShareData {
    struct Person: Identifiable {
        let id: UUID
        let name: String
        let label: String
        let colorIndex: Int
        let cents: Int
        let isMe: Bool
        let isPaid: Bool
        let link: String

        var color: Color { SplitrColors.person(colorIndex) }
        var uiColor: UIColor {
            UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
        }
    }

    struct Line: Identifiable {
        let id: UUID
        let name: String
        let cents: Int
        let people: [Person]
    }

    let title: String
    let date: Date
    let lines: [Line]
    let people: [Person]
    let itemsCents: Int
    let tipCents: Int
    let totalCents: Int

    init(bill: Bill) {
        let shares = bill.shares
        let participants = bill.sortedParticipants
        let labels = Self.labels(for: participants)
        let people = participants.map { p in
            Person(id: p.id, name: p.name, label: labels[p.id] ?? p.initial, colorIndex: p.colorIndex,
                   cents: shares[p.id]?.totalCents ?? 0, isMe: p.isMe, isPaid: p.isPaid,
                   link: p.isMe ? "" : p.effectivePayLink)
        }
        let byID = Dictionary(uniqueKeysWithValues: people.map { ($0.id, $0) })
        title = bill.displayTitle
        date = bill.date
        lines = bill.sortedItems.map { item in
            let name = item.quantity > 1 ? "\(item.quantity)× \(item.name)" : item.name
            return Line(id: item.id, name: name, cents: item.priceCents,
                        people: people.filter { item.isAssigned(to: $0.id) && byID[$0.id] != nil })
        }
        self.people = people.filter { $0.cents != 0 || $0.isMe }
        itemsCents = bill.itemsTotalCents
        tipCents = bill.tipCents
        totalCents = bill.grandTotalCents
    }

    /// Eén letter per persoon; twee letters als de eerste letter dubbel voorkomt.
    static func labels(for people: [Participant]) -> [UUID: String] {
        var counts: [String: Int] = [:]
        for p in people { counts[p.initial, default: 0] += 1 }
        var result: [UUID: String] = [:]
        for p in people {
            if counts[p.initial, default: 0] > 1 {
                let letters = p.name.trimmingCharacters(in: .whitespaces).filter(\.isLetter)
                result[p.id] = String(letters.prefix(2)).capitalized
            } else {
                result[p.id] = p.initial
            }
        }
        return result
    }

    var dateText: String { date.formatted(.dateTime.weekday(.wide).day().month(.wide).year()) }

    /// Bestandsnaam zonder tekens die Mail of WhatsApp niet lusten.
    var fileStem: String {
        let day = date.formatted(.dateTime.day().month(.twoDigits).year())
        let raw = "Splitr – \(title) \(day)"
        let bad = CharacterSet(charactersIn: "/\\?%*|\"<>:")
        return raw.components(separatedBy: bad).joined(separator: "-")
    }
}
