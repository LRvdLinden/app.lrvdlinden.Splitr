import SwiftData
import SwiftUI

/// Alles over één persoon: wat nog openstaat per bon, wat al betaald is,
/// en een herinneringsbericht om te sturen.
struct PersonDetailView: View {
    let personKey: String
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Query(sort: \Bill.date, order: .reverse) private var bills: [Bill]
    @Environment(\.dismiss) private var dismiss
    @State private var trigger = 0
    @State private var copied = false
    @State private var billToDelete: Bill?
    @State private var removal: Removal?
    @State private var confirmRemoveAll = false

    /// Iemand uit één bon halen.
    private struct Removal {
        let participant: Participant
        let bill: Bill
    }

    var body: some View {
        let ledger = Ledger(bills: bills)
        Group {
            if let person = ledger.person(personKey) {
                content(person)
            } else {
                ContentUnavailableView("No open payments", systemImage: "checkmark.circle")
            }
        }
        .sensoryFeedback(.success, trigger: trigger)
        .confirmDeleteBill($billToDelete, context: context)
    }

    private func content(_ person: Ledger.Person) -> some View {
        let message = Self.reminderMessage(for: person)
        let removalName = removal?.participant.name ?? ""
        return List {
            Section {
                HStack(spacing: 14) {
                    PersonBadge(initial: person.initial, colorIndex: person.colorIndex, size: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        (person.openCents > 0 ? Text("Still has to pay you") : Text("Has paid everything"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                        Text(verbatim: Money.format(person.openCents))
                            .font(.system(size: 30, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(person.openCents > 0 ? Theme.warning : Theme.deep)
                            .contentTransition(.numericText())
                        Text("Paid \(Money.format(person.paidCents)) of \(Money.format(person.totalCents))")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 6)
                .accessibilityElement(children: .combine)
            }

            if !person.open.isEmpty {
                Section("Open receipts") {
                    ForEach(person.open) { entry in
                        EntryRow(entry: entry) { toggle(entry) }
                            .swipeActions {
                                Button(role: .destructive) { billToDelete = entry.bill } label: {
                                    Label("Delete receipt", systemImage: "trash")
                                }
                                Button { removal = Removal(participant: entry.participant, bill: entry.bill) } label: {
                                    Label("Remove from receipt", systemImage: "person.badge.minus")
                                }
                                .tint(.orange)
                            }
                    }
                }
            }

            if !person.paid.isEmpty {
                Section("Paid") {
                    ForEach(person.paid) { entry in
                        EntryRow(entry: entry) { toggle(entry) }
                            .swipeActions {
                                Button(role: .destructive) { billToDelete = entry.bill } label: {
                                    Label("Delete receipt", systemImage: "trash")
                                }
                                Button { removal = Removal(participant: entry.participant, bill: entry.bill) } label: {
                                    Label("Remove from receipt", systemImage: "person.badge.minus")
                                }
                                .tint(.orange)
                            }
                    }
                }
            }

            if person.openCents > 0 {
                Section {
                    Text(verbatim: message)
                        .font(.callout)
                        .textSelection(.enabled)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(light: 0xD9F7E6, dark: 0x1B3A30),
                                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                    Button {
                        var allowed = CharacterSet.urlQueryAllowed
                        allowed.remove(charactersIn: "&+=?#")
                        let text = message.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
                        if let url = URL(string: "whatsapp://send?text=\(text)") {
                            openURL(url) { accepted in
                                if !accepted { UIPasteboard.general.string = message; copied = true }
                            }
                        }
                    } label: {
                        Label("Send reminder in WhatsApp", systemImage: "bubble.left.and.bubble.right")
                    }
                    ShareLink(item: message) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        UIPasteboard.general.string = message
                        copied = true
                    } label: {
                        if copied {
                            Label("Copied", systemImage: "checkmark")
                        } else {
                            Label("Copy message", systemImage: "doc.on.doc")
                        }
                    }
                } header: {
                    Text("Reminder for \(person.name)")
                }

                Section {
                    Button {
                        for entry in person.open {
                            entry.participant.setPaid(true)
                            Reminders.cancel(for: entry.participant)
                        }
                        save()
                    } label: {
                        Label("Mark everything as paid", systemImage: "checkmark.circle")
                    }
                }
            }

            Section {
                Button(role: .destructive) { confirmRemoveAll = true } label: {
                    Label("Remove \(person.name) from all receipts", systemImage: "person.badge.minus")
                }
            } footer: {
                Text("Swipe left on a receipt to delete it or to remove only this person from it.")
            }
        }
        .confirmationDialog(Text("Remove \(removalName) from this receipt?"),
                            isPresented: Binding(get: { removal != nil }, set: { if !$0 { removal = nil } }),
                            titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                if let removal { Deletion.remove(removal.participant, from: removal.bill, in: context) }
                removal = nil
                trigger += 1
            }
        } message: {
            Text("What only this person had is no longer assigned; shared lines are split among the others.")
        }
        .confirmationDialog(Text("Remove \(person.name) from all receipts?"),
                            isPresented: $confirmRemoveAll, titleVisibility: .visible) {
            Button("Remove from all receipts", role: .destructive) {
                let entries = person.open + person.paid
                dismiss()
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(450))
                    for entry in entries { Deletion.remove(entry.participant, from: entry.bill, in: context) }
                }
            }
        } message: {
            Text("The receipts stay. What only this person had is no longer assigned; shared lines are split among the others.")
        }
        .navigationTitle(Text(verbatim: person.name))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: copied) { _, value in
            guard value else { return }
            Task { try? await Task.sleep(for: .seconds(2)); copied = false }
        }
    }

    private func toggle(_ entry: Ledger.Entry) {
        let p = entry.participant
        p.setPaid(!p.isPaid)
        if p.isPaid { Reminders.cancel(for: p) } else { Reminders.schedule(for: entry.bill) }
        save()
    }

    private func save() {
        try? context.save()
        trigger += 1
        AppModel.refreshWidgets()
    }

    /// "Hoi Mark, je hebt nog €39,20 open bij mij: …"
    static func reminderMessage(for person: Ledger.Person) -> String {
        var lines = [String(localized: "Hi \(person.name), you still owe me \(Money.plain(person.openCents)):")]
        for entry in person.open {
            let date = entry.bill.date.formatted(.dateTime.day().month(.abbreviated))
            var line = "\(entry.bill.displayTitle) (\(date)) \(Money.plain(entry.cents))"
            let link = entry.participant.effectivePayLink
            if !link.isEmpty { line += "\n\(link)" }
            lines.append(line)
        }
        lines.append(String(localized: "Could you transfer it? Thanks!"))
        return lines.joined(separator: "\n")
    }
}

/// Eén bon van deze persoon, met afvinken.
private struct EntryRow: View {
    let entry: Ledger.Entry
    let toggle: () -> Void

    var body: some View {
        let paid = entry.participant.isPaid
        HStack(spacing: 12) {
            NavigationLink(value: HomeRoute.bill(entry.bill.id)) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: entry.bill.displayTitle).font(.body.weight(.semibold))
                        Group {
                            if paid, let at = entry.participant.paidAt {
                                let when = at.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
                                Text("Paid \(when)")
                                    .foregroundStyle(Theme.accent)
                            } else if paid {
                                Text("Has paid").foregroundStyle(Theme.accent)
                            } else {
                                (Text(entry.bill.date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                                 + Text(verbatim: ", ")
                                 + Text("\(Ledger.daysSince(entry.bill.date)) days open"))
                                    .foregroundStyle(Theme.warning)
                            }
                        }
                        .font(.caption)
                    }
                    Spacer()
                    Text(verbatim: Money.format(entry.cents))
                        .font(.headline)
                        .monospacedDigit()
                        .foregroundStyle(paid ? Theme.accent : Color.primary)
                }
            }
            Button(action: toggle) {
                Image(systemName: paid ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(paid ? Theme.accent : Color.secondary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(paid ? Text("Mark as not paid") : Text("Mark as paid"))
        }
    }
}
