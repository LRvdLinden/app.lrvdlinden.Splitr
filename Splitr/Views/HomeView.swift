import SwiftData
import SwiftUI

/// Bestemmingen vanaf het dashboard.
enum HomeRoute: Hashable {
    case bill(UUID)
    case person(String)
    case allBills
}

/// Startscherm: dashboard met wat nog openstaat, wat binnen is en wie je nog moet betalen.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @Query(sort: \Bill.date, order: .reverse) private var bills: [Bill]
    @State private var path = NavigationPath()
    @State private var showSettings = false
    /// Personen die je zojuist op betaald zette: blijven even doorgestreept staan.
    @State private var justPaid: Set<String> = []
    @State private var paidTrigger = 0

    var body: some View {
        @Bindable var model = model
        let ledger = Ledger(bills: bills)
        NavigationStack(path: $path) {
            Group {
                if bills.isEmpty {
                    ContentUnavailableView {
                        Label("No receipts yet", systemImage: "doc.text.viewfinder")
                    } description: {
                        Text("Scan or upload a receipt to split it with your group.")
                    } actions: {
                        Button("New receipt") { model.showNewBill = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    dashboard(ledger)
                }
            }
            .navigationTitle(Text(verbatim: "Splitr"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel(Text("Settings"))
                }
            }
            .navigationDestination(for: HomeRoute.self) { route in
                switch route {
                case .bill(let id):
                    if let bill = bills.first(where: { $0.id == id }) {
                        BillDetailView(bill: bill)
                    } else {
                        ContentUnavailableView("Receipt not found", systemImage: "questionmark.folder")
                    }
                case .person(let key):
                    PersonDetailView(personKey: key)
                case .allBills:
                    AllBillsView()
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !bills.isEmpty {
                    Button { model.showNewBill = true } label: {
                        Label("New receipt", systemImage: "plus")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                    .background(.bar)
                }
            }
        }
        .sheet(isPresented: $model.showNewBill, onDismiss: { AppModel.refreshWidgets() }) {
            NewBillFlow { bill in
                path.append(HomeRoute.bill(bill.id))
            }
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .sensoryFeedback(.success, trigger: paidTrigger)
        .onChange(of: model.openBillID) { _, id in
            guard let id else { return }
            path = NavigationPath()
            path.append(HomeRoute.bill(id))
            model.openBillID = nil
        }
    }

    // MARK: - Dashboard

    private func dashboard(_ ledger: Ledger) -> some View {
        let shown = ledger.people.filter { $0.openCents > 0 || justPaid.contains($0.key) }
            .sorted { ($0.openCents, $0.name) > ($1.openCents, $1.name) }
        return List {
            Section {
                SummaryCards(ledger: ledger)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            if !shown.isEmpty {
                Section {
                    ForEach(shown) { person in
                        DebtorRow(person: person, justPaid: justPaid.contains(person.key)) {
                            markAllPaid(person)
                        } open: {
                            path.append(HomeRoute.person(person.key))
                        }
                    }
                } header: {
                    HStack {
                        Text("Who still has to pay you")
                        Spacer()
                        Text("all receipts").textCase(nil)
                    }
                }
            }

            Section {
                ForEach(bills.prefix(4)) { bill in
                    NavigationLink(value: HomeRoute.bill(bill.id)) { BillRow(bill: bill) }
                }
                if bills.count > 4 {
                    NavigationLink(value: HomeRoute.allBills) {
                        Text("All receipts (\(bills.count))")
                            .foregroundStyle(Theme.accent)
                            .fontWeight(.semibold)
                    }
                }
            } header: {
                Text("Recent receipts")
            }
        }
    }

    private func markAllPaid(_ person: Ledger.Person) {
        guard person.openCents > 0 else {
            justPaid.remove(person.key)
            return
        }
        for entry in person.open {
            entry.participant.setPaid(true)
            Reminders.cancel(for: entry.participant)
        }
        try? context.save()
        justPaid.insert(person.key)
        paidTrigger += 1
        AppModel.refreshWidgets()
    }
}

/// Groene kaart "Nog te ontvangen" met daaronder "Al ontvangen" en "Open bonnen".
struct SummaryCards: View {
    let ledger: Ledger

    var body: some View {
        VStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Still to receive")
                    .font(.subheadline.weight(.medium))
                    .opacity(0.9)
                Text(verbatim: Money.format(ledger.openCents))
                    .font(.system(size: 36, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Group {
                    if ledger.debtors.isEmpty {
                        Text("Everyone has paid")
                    } else {
                        Text("From \(ledger.debtors.count) people") + Text(verbatim: ", ") +
                            Text("\(ledger.openBillCount) receipts")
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

            HStack(spacing: 10) {
                MiniCard(title: "Received", value: Money.format(ledger.receivedCents)) {
                    let pct = ledger.receivedFraction.formatted(.percent.precision(.fractionLength(0)))
                    Text("\(pct) of everything")
                        .foregroundStyle(.secondary)
                }
                MiniCard(title: "Open receipts", value: "\(ledger.openBillCount)") {
                    if ledger.draftCount > 0 {
                        Text("\(ledger.draftCount) drafts to finish")
                            .foregroundStyle(Theme.warning)
                    } else {
                        Text("No drafts").foregroundStyle(.secondary)
                    }
                }
            }
        }
        .animation(.snappy, value: ledger.openCents)
    }
}

struct MiniCard<Footer: View>: View {
    let title: LocalizedStringKey
    let value: String
    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(verbatim: value)
                .font(.title3.weight(.heavy))
                .foregroundStyle(Theme.deep)
                .monospacedDigit()
                .contentTransition(.numericText())
            footer.font(.caption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Eén persoon die je nog moet betalen, opgeteld over alle bonnen.
struct DebtorRow: View {
    let person: Ledger.Person
    let justPaid: Bool
    let markPaid: () -> Void
    let open: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: open) {
                HStack(spacing: 12) {
                    PersonBadge(initial: person.initial, colorIndex: person.colorIndex, size: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: person.name).font(.body.weight(.semibold))
                        subtitle
                            .font(.caption)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 8)
                    Text(verbatim: Money.format(justPaid ? person.paidCents : person.openCents))
                        .font(.headline)
                        .monospacedDigit()
                        .strikethrough(justPaid)
                        .foregroundStyle(justPaid ? Color.secondary : Color.primary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: markPaid) {
                Image(systemName: justPaid ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(justPaid ? Theme.accent : Color.secondary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .disabled(justPaid)
            .accessibilityLabel(justPaid ? Text("Has paid") : Text("Mark as paid for all receipts"))
        }
    }

    @ViewBuilder private var subtitle: some View {
        if justPaid {
            Text("Paid just now").foregroundStyle(Theme.accent)
        } else if person.open.count == 1, let entry = person.open.first {
            let days = Ledger.daysSince(entry.bill.date)
            (Text(verbatim: entry.bill.displayTitle + ", ") + Text("\(days) days open"))
                .foregroundStyle(Theme.warning)
        } else {
            let titles = person.open.map(\.bill.displayTitle).joined(separator: ", ")
            (Text("\(person.open.count) receipts") + Text(verbatim: ": " + titles))
                .foregroundStyle(Theme.warning)
        }
    }
}

/// Alle bonnen, met zoeken en de indeling open / concept / afgerond.
struct AllBillsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Bill.date, order: .reverse) private var bills: [Bill]
    @State private var search = ""
    @State private var billToDelete: Bill?

    private var filtered: [Bill] {
        let q = search.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return bills }
        return bills.filter { bill in
            bill.title.localizedCaseInsensitiveContains(q)
                || (bill.participants ?? []).contains { $0.name.localizedCaseInsensitiveContains(q) }
        }
    }

    var body: some View {
        List {
            section("Waiting for payment", filtered.filter { $0.isFinished && $0.outstandingCents > 0 })
            section("Drafts", filtered.filter { !$0.isFinished })
            section("Settled", filtered.filter { $0.isFinished && $0.outstandingCents <= 0 })
        }
        .navigationTitle("All receipts")
        .searchable(text: $search, prompt: Text("Search receipts or names"))
        .overlay {
            if filtered.isEmpty && !search.isEmpty {
                ContentUnavailableView.search(text: search)
            }
        }
        .confirmationDialog("Delete this receipt?", isPresented: Binding(
            get: { billToDelete != nil }, set: { if !$0 { billToDelete = nil } }), titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let bill = billToDelete {
                    Reminders.cancelAll(for: bill)
                    context.delete(bill)
                    try? context.save()
                    AppModel.refreshWidgets()
                }
                billToDelete = nil
            }
        } message: {
            Text("The split and who has paid will be removed from all your devices.")
        }
    }

    @ViewBuilder
    private func section(_ title: LocalizedStringKey, _ items: [Bill]) -> some View {
        if !items.isEmpty {
            Section(title) {
                ForEach(items) { bill in
                    NavigationLink(value: HomeRoute.bill(bill.id)) { BillRow(bill: bill) }
                        .swipeActions {
                            Button(role: .destructive) { billToDelete = bill } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }
        }
    }
}

struct BillRow: View {
    let bill: Bill

    var body: some View {
        let people = bill.sortedParticipants
        let others = people.filter { !$0.isMe }
        let paid = others.filter(\.isPaid).count
        HStack(spacing: 12) {
            ZStack(alignment: .leading) {
                ForEach(Array(people.prefix(3).enumerated()), id: \.offset) { i, p in
                    PersonBadge(initial: p.initial, colorIndex: p.colorIndex, size: 28)
                        .overlay(Circle().strokeBorder(Color(.secondarySystemGroupedBackground), lineWidth: 2))
                        .offset(x: CGFloat(i) * 14)
                }
            }
            .frame(width: 58, alignment: .leading)

            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: bill.displayTitle)
                    .font(.headline)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(bill.date, format: .dateTime.day().month(.abbreviated))
                    if !bill.isFinished {
                        Text("Draft").foregroundStyle(Theme.warning)
                    } else if !others.isEmpty {
                        Text("\(paid) of \(others.count) paid")
                            .foregroundStyle(paid == others.count ? Theme.accent : .secondary)
                    }
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            Spacer()
            Text(verbatim: Money.format(bill.grandTotalCents))
                .font(.headline)
                .monospacedDigit()
        }
        .padding(.vertical, 4)
    }
}
