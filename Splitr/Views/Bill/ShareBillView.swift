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
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(SettingsKey.payApp) private var payAppRaw = PayApp.tikkie.rawValue
    @AppStorage(SettingsKey.perPersonLinks) private var perPersonLinks = true
    @State private var tracker = PaymentRequestTracker()
    @State private var requestPerson: Participant?
    @State private var linkTrigger = 0
    @State private var copied = false
    @State private var paidTrigger = 0
    @State private var showReceipt = false
    @State private var permissionDenied = false
    @State private var confirmDelete = false
    @Environment(\.dismiss) private var dismiss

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

            if perPersonLinks {
                let debtors = debtorShares(shares)
                if tracker.linkReady, !debtors.isEmpty {
                    Section {
                        LinkFoundBanner(people: debtors, initialID: tracker.pendingID,
                                        assign: { person, link in
                                            person.payLink = link
                                            try? context.save()
                                            tracker.clear()
                                            linkTrigger += 1
                                        },
                                        dismiss: { tracker.clear() })
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    }
                }
                if !debtors.isEmpty {
                    Section {
                        ForEach(debtors, id: \.0.id) { person, cents in
                            PaymentRequestRow(person: person, cents: cents, app: payApp) {
                                requestPerson = person
                            }
                        }
                    } header: {
                        Text("Payment request per person")
                    } footer: {
                        Text("Everyone gets their own link, so you can see who has paid. Splitr copies the amount and opens \(payApp.name); you make the request yourself.")
                    }
                }
                Section {
                    TextField("One link for everyone (optional)", text: $bill.payLink, axis: .vertical)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } footer: {
                    Text("Used for people without their own link.")
                }
            } else {
                Section {
                    TextField("Paste your Tikkie or payment link", text: $bill.payLink, axis: .vertical)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    if payApp.canOpen {
                        Button {
                            UIPasteboard.general.string = bill.groupAmountsText()
                            payApp.open(with: openURL)
                        } label: {
                            Label("Open \(payApp.name)", systemImage: "arrow.up.forward.app")
                        }
                    }
                } header: {
                    Text("Payment link")
                } footer: {
                    Text("Create a payment request in Tikkie or your banking app and paste the link here; Splitr adds it to the message. When you open the app, the amounts per person are copied for you.")
                }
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
                Section {
                    Button(role: .destructive) { confirmDelete = true } label: {
                        Label("Delete receipt", systemImage: "trash")
                    }
                }
            }
        }
        .navigationTitle(isNew ? Text("Share") : Text(verbatim: bill.displayTitle))
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: paidTrigger)
        .sensoryFeedback(.success, trigger: linkTrigger)
        .sheet(item: $requestPerson) { person in
            PaymentRequestSheet(person: person, bill: bill,
                                cents: shares[person.id]?.totalCents ?? 0, tracker: tracker)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { tracker.check() }
        }
        .toolbar {
            if let onDone {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: onDone).fontWeight(.semibold)
                }
            }
        }
        .sheet(isPresented: $showReceipt) { ReceiptImageView(data: bill.receiptImage) }
        .confirmationDialog("Delete this receipt?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                let target = bill
                dismiss()
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(450))
                    Deletion.delete(target, in: context)
                }
            }
        } message: {
            Text("The split and who has paid will be removed from all your devices.")
        }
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

extension ShareBillView {
    private var payApp: PayApp { PayApp(rawValue: payAppRaw) ?? .tikkie }

    /// Iedereen behalve jij met een deel groter dan nul.
    private func debtorShares(_ shares: [UUID: SplitShare]) -> [(Participant, Int)] {
        bill.sortedParticipants.compactMap { person in
            let cents = shares[person.id]?.totalCents ?? 0
            return (!person.isMe && cents > 0) ? (person, cents) : nil
        }
    }
}

struct BillDetailView: View {
    let bill: Bill
    var body: some View { ShareBillView(bill: bill, isNew: false) }
}

extension Bill {
    /// Kant-en-klaar bericht voor WhatsApp, iMessage of Tikkie.
    func groupMessage(perPerson: Bool = PayApp.perPersonLinks) -> String {
        let s = shares
        let dateText = date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        let totalLine = tipCents > 0
            ? String(localized: "Total \(Money.plain(grandTotalCents)) incl. \(Money.plain(tipCents)) tip.")
            : String(localized: "Total \(Money.plain(grandTotalCents)).")
        let open = sortedParticipants.filter { !$0.isMe && !$0.isPaid && (s[$0.id]?.totalCents ?? 0) > 0 }

        // Met eigen links: per persoon het bedrag met de eigen link eronder.
        if perPerson, open.contains(where: \.hasOwnPayLink) {
            var lines = ["\(displayTitle), \(dateText)", totalLine, ""]
            for person in sortedParticipants {
                let cents = s[person.id]?.totalCents ?? 0
                guard cents > 0 else { continue }
                let amount = "\(person.name) \(Money.plain(cents))"
                if person.isMe || !person.isPaid && !open.contains(where: { $0.id == person.id }) {
                    lines.append(amount)
                } else if person.isPaid {
                    lines.append(String(localized: "\(amount) (paid)"))
                } else {
                    lines.append(amount)
                    let link = person.effectivePayLink
                    if !link.isEmpty { lines.append(link) }
                    lines.append("")
                }
            }
            if lines.last == "" { lines.removeLast() }
            lines.append(String(localized: "Thanks, everyone!"))
            return lines.joined(separator: "\n")
        }

        var lines = ["\(displayTitle), \(dateText)", groupAmountsText(shares: s), totalLine]
        if !open.isEmpty {
            let names = ListFormatter.localizedString(byJoining: open.map(\.name))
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
