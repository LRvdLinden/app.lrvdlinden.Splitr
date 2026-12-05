import SwiftData
import SwiftUI

/// Stap 4 (en detailscherm): bedragen per persoon, betaallink, groepsbericht,
/// wie al betaald heeft en herinneringen.
struct ShareBillView: View {
    @Bindable var bill: Bill
    let isNew: Bool
    var onDone: (() -> Void)?

    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @State private var copied = false
    @State private var paidTrigger = 0
    @State private var showReceipt = false
    @State private var permissionDenied = false

    var body: some View {
        let shares = bill.shares
        let message = bill.groupMessage()
        List {
            Section {
                SummaryCard(bill: bill)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section("Per person") {
                ForEach(bill.sortedParticipants) { person in
                    PaymentRow(person: person, cents: shares[person.id]?.totalCents ?? 0) {
                        person.setPaid(!person.isPaid)
                        if person.isPaid { Reminders.cancel(for: person) } else { Reminders.schedule(for: bill) }
                        try? context.save()
                        AppModel.refreshWidgets()
                        paidTrigger += 1
                    }
                }
                if !bill.unassignedItems.isEmpty {
                    Label("\(bill.unassignedItems.count) lines not assigned yet", systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(Theme.warning)
                }
            }

            Section {
                TextField("Paste your Tikkie or payment link", text: $bill.payLink, axis: .vertical)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button {
                    UIPasteboard.general.string = bill.groupAmountsText()
                    openURL(SplitrLinks.tikkieApp) { accepted in
                        if !accepted { openURL(SplitrLinks.tikkieStore) }
                    }
                } label: {
                    Label("Open Tikkie", systemImage: "arrow.up.forward.app")
                }
            } header: {
                Text("Payment link")
            } footer: {
                Text("Create a payment request in Tikkie or your banking app and paste the link here; Splitr adds it to the message. When you open Tikkie, the amounts per person are copied for you.")
            }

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
                    UIPasteboard.general.string = message
                    copied = true
                } label: {
                    if copied {
                        Label("Copied", systemImage: "checkmark")
                    } else {
                        Label("Copy message", systemImage: "doc.on.doc")
                    }
                }
                .sensoryFeedback(.success, trigger: copied)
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
                    Label("Share in WhatsApp", systemImage: "bubble.left.and.bubble.right")
                }
                ShareLink(item: message) {
                    Label("Share", systemImage: "square.and.arrow.up")
                }
            } header: {
                Text("Message for the group")
            }

            Section {
                Picker("Remind me", selection: $bill.reminderDays) {
                    Text("Off").tag(0)
                    Text("After 1 day").tag(1)
                    Text("After 3 days").tag(3)
                    Text("After 7 days").tag(7)
                }
                .onChange(of: bill.reminderDays) { _, days in
                    guard days > 0 else { Reminders.schedule(for: bill); return }
                    Task {
                        if await Reminders.requestPermission() {
                            Reminders.schedule(for: bill)
                        } else {
                            permissionDenied = true
                        }
                    }
                }
            } footer: {
                Text("You get a notification on this device if someone still has not paid. Nothing is sent to others.")
            }

            if !isNew {
                Section("Edit") {
                    NavigationLink { ReviewItemsView(bill: bill) } label: {
                        Label("Lines and receipt", systemImage: "list.bullet.rectangle")
                    }
                    NavigationLink { PeopleView(bill: bill) } label: {
                        Label("People", systemImage: "person.2")
                    }
                    NavigationLink { AssignView(bill: bill) } label: {
                        Label("Who had what and tip", systemImage: "square.grid.3x3.topleft.filled")
                    }
                    if bill.receiptImage != nil {
                        Button { showReceipt = true } label: {
                            Label("View receipt", systemImage: "doc.text.image")
                        }
                    }
                }
            }
        }
        .navigationTitle(isNew ? Text("Share") : Text(verbatim: bill.displayTitle))
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: paidTrigger)
        .toolbar {
            if let onDone {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: onDone).fontWeight(.semibold)
                }
            }
        }
        .sheet(isPresented: $showReceipt) { ReceiptImageView(data: bill.receiptImage) }
        .alert("Notifications are off", isPresented: $permissionDenied) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            Button("OK", role: .cancel) {}
        } message: {
            Text("Allow notifications for Splitr in Settings to get reminders.")
        }
        .onChange(of: copied) { _, value in
            guard value else { return }
            Task { try? await Task.sleep(for: .seconds(2)); copied = false }
        }
        .onDisappear {
            try? context.save()
            if bill.isFinished { Reminders.schedule(for: bill) }
            AppModel.refreshWidgets()
        }
    }
}

/// Groene kaart met het totaal.
struct SummaryCard: View {
    let bill: Bill

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: "\(bill.displayTitle) · \(bill.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))")
                .font(.subheadline.weight(.medium))
                .opacity(0.9)
            Text(verbatim: Money.format(bill.grandTotalCents))
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .monospacedDigit()
            Group {
                if bill.tipCents > 0 {
                    Text("\(Money.format(bill.itemsTotalCents)) food and drinks + \(Money.format(bill.tipCents)) tip · you paid")
                } else {
                    Text("You paid the bill")
                }
            }
            .font(.subheadline)
            .opacity(0.9)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color(light: 0x0F7A5C, dark: 0x13866A),
                    in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct PaymentRow: View {
    let person: Participant
    let cents: Int
    let toggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            PersonBadge(initial: person.initial, colorIndex: person.colorIndex)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: person.name).font(.body.weight(.semibold))
                Group {
                    if person.isMe {
                        Text("Your share").foregroundStyle(.secondary)
                    } else if person.isPaid {
                        Text("Has paid").foregroundStyle(Theme.accent)
                    } else {
                        Text("Still has to pay you").foregroundStyle(Theme.warning)
                    }
                }
                .font(.caption)
            }
            Spacer()
            Text(verbatim: Money.format(cents))
                .font(.headline)
                .monospacedDigit()
            if !person.isMe {
                Button(action: toggle) {
                    Image(systemName: person.isPaid ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(person.isPaid ? Theme.accent : Color.secondary)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(person.isPaid ? Text("Mark as not paid") : Text("Mark as paid"))
            }
        }
    }
}

struct BillDetailView: View {
    let bill: Bill
    var body: some View { ShareBillView(bill: bill, isNew: false) }
}

extension Bill {
    /// Kant-en-klaar bericht voor WhatsApp, iMessage of Tikkie.
    func groupMessage() -> String {
        let s = shares
        let dateText = date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        var lines = ["\(displayTitle), \(dateText)", groupAmountsText(shares: s)]
        if tipCents > 0 {
            lines.append(String(localized: "Total \(Money.plain(grandTotalCents)) incl. \(Money.plain(tipCents)) tip."))
        } else {
            lines.append(String(localized: "Total \(Money.plain(grandTotalCents))."))
        }
        let debtors = sortedParticipants.filter { !$0.isMe && !$0.isPaid && (s[$0.id]?.totalCents ?? 0) > 0 }.map(\.name)
        if !debtors.isEmpty {
            let names = ListFormatter.localizedString(byJoining: debtors)
            let link = payLink.trimmingCharacters(in: .whitespacesAndNewlines)
            if link.isEmpty {
                lines.append(String(localized: "\(names): could you transfer your share? Thanks!"))
            } else {
                lines.append(String(localized: "\(names): could you pay your share via this link? Thanks!"))
                lines.append(link)
            }
        }
        return lines.joined(separator: "\n")
    }

    /// "Léon €23,40 · Sanne €18,10 · Mark €31,75"
    func groupAmountsText(shares: [UUID: SplitShare]? = nil) -> String {
        let s = shares ?? self.shares
        return sortedParticipants
            .map { "\($0.name) \(Money.plain(s[$0.id]?.totalCents ?? 0))" }
            .joined(separator: " · ")
    }
}
