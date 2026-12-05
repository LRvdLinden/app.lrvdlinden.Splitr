import SwiftData
import SwiftUI

/// Startscherm: wat er nog openstaat en alle eerdere bonnen.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @Query(sort: \Bill.date, order: .reverse) private var bills: [Bill]
    @State private var path = NavigationPath()
    @State private var showSettings = false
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
    private var open: [Bill] { filtered.filter { $0.isFinished && $0.outstandingCents > 0 } }
    private var settled: [Bill] { filtered.filter { $0.isFinished && $0.outstandingCents <= 0 } }
    private var drafts: [Bill] { filtered.filter { !$0.isFinished } }
    private var outstanding: Int { bills.filter(\.isFinished).reduce(0) { $0 + $1.outstandingCents } }
    private var debtors: Int {
        bills.filter(\.isFinished).reduce(0) { total, bill in
            let s = bill.shares
            return total + bill.sortedParticipants.filter { !$0.isMe && !$0.isPaid && (s[$0.id]?.totalCents ?? 0) > 0 }.count
        }
    }

    var body: some View {
        @Bindable var model = model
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
                    list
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
            .navigationDestination(for: UUID.self) { id in
                if let bill = bills.first(where: { $0.id == id }) {
                    BillDetailView(bill: bill)
                } else {
                    ContentUnavailableView("Receipt not found", systemImage: "questionmark.folder")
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
                path.append(bill.id)
            }
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .onChange(of: model.openBillID) { _, id in
            guard let id else { return }
            path = NavigationPath()
            path.append(id)
            model.openBillID = nil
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

    private var list: some View {
        List {
            if outstanding > 0 && search.isEmpty {
                Section {
                    OutstandingCard(cents: outstanding, people: debtors)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }
            section("Waiting for payment", open)
            section("Drafts", drafts)
            section("Settled", settled)
        }
        .searchable(text: $search, prompt: Text("Search receipts or names"))
        .overlay {
            if filtered.isEmpty && !search.isEmpty {
                ContentUnavailableView.search(text: search)
            }
        }
    }

    @ViewBuilder
    private func section(_ title: LocalizedStringKey, _ items: [Bill]) -> some View {
        if !items.isEmpty {
            Section(title) {
                ForEach(items) { bill in
                    NavigationLink(value: bill.id) { BillRow(bill: bill) }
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

struct OutstandingCard: View {
    let cents: Int
    let people: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Still to receive")
                .font(.subheadline.weight(.medium))
                .opacity(0.9)
            Text(verbatim: Money.format(cents))
                .font(.system(size: 36, weight: .heavy, design: .rounded))
                .monospacedDigit()
            Text("From \(people) people")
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

struct BillRow: View {
    let bill: Bill

    var body: some View {
        let people = bill.sortedParticipants
        let others = people.filter { !$0.isMe }
        let paid = others.filter(\.isPaid).count
        HStack(spacing: 12) {
            ZStack {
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
                    Text(bill.date, format: .dateTime.day().month(.abbreviated).year())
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
