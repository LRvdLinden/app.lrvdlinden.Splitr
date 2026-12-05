import SwiftData
import SwiftUI

/// Stap 3: per regel aantikken wie het had, en de fooi kiezen.
struct AssignView: View {
    @Bindable var bill: Bill
    var onNext: (() -> Void)?
    @State private var paidText = ""
    @State private var tapCount = 0

    var body: some View {
        let shares = bill.shares
        let people = bill.sortedParticipants
        List {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(people) { p in
                            VStack(spacing: 4) {
                                PersonBadge(initial: p.initial, colorIndex: p.colorIndex, size: 30)
                                Text(verbatim: p.name)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                Text(verbatim: Money.format(shares[p.id]?.totalCents ?? 0))
                                    .font(.headline)
                                    .monospacedDigit()
                            }
                            .frame(minWidth: 92)
                            .padding(.vertical, 10)
                            .padding(.horizontal, 8)
                            .background(Color(.secondarySystemGroupedBackground),
                                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(bill.sortedItems) { item in
                    AssignRow(item: item, people: people) { tapCount += 1 }
                }
            } header: {
                Text("Who had what?")
            } footer: {
                Text("Tap the initials of everyone who had a line. Shared lines are split equally. Touch and hold a line for everyone or no one.")
            }

            Section {
                Picker("Tip", selection: $bill.tipModeRaw) {
                    Text("None").tag(TipMode.none.rawValue)
                    Text("Percentage").tag(TipMode.percent.rawValue)
                    Text("Amount paid").tag(TipMode.total.rawValue)
                }
                .pickerStyle(.segmented)

                if bill.tipMode == .percent {
                    Picker("Percentage", selection: Binding(
                        get: { Int(bill.tipPercent) }, set: { bill.tipPercent = Double($0) })) {
                        ForEach([5, 10, 15, 20], id: \.self) { Text(verbatim: "\($0)%").tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                if bill.tipMode == .total {
                    HStack {
                        Text("Total paid incl. tip")
                        Spacer()
                        TextField(Money.editString(bill.itemsTotalCents), text: $paidText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                            .frame(maxWidth: 110)
                            .onChange(of: paidText) { _, t in bill.paidTotalCents = Money.parse(t) ?? 0 }
                    }
                }
                AmountRow(title: "Food and drinks", cents: bill.itemsTotalCents)
                AmountRow(title: "Tip", cents: bill.tipCents)
                AmountRow(title: "Total", cents: bill.grandTotalCents, bold: true)
            } header: {
                Text("Tip")
            } footer: {
                Text("The tip is shared in proportion to what everyone had.")
            }
        }
        .navigationTitle("Split")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: tapCount)
        .onAppear {
            if bill.paidTotalCents > 0 { paidText = Money.editString(bill.paidTotalCents) }
        }
        .safeAreaInset(edge: .bottom) {
            if let onNext {
                VStack(spacing: 6) {
                    let open = bill.unassignedItems.count
                    if open > 0 {
                        Text("\(open) lines not assigned yet")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.warning)
                    }
                    Button(action: onNext) {
                        Text("Total \(Money.format(bill.grandTotalCents)) · next")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(.bar)
            }
        }
    }
}

struct AssignRow: View {
    @Bindable var item: BillItem
    let people: [Participant]
    let onTap: () -> Void

    var body: some View {
        let count = item.assignedIDs.filter { id in people.contains { $0.id == id } }.count
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: item.quantity > 1 ? "\(item.quantity)× \(item.name)" : item.name)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(verbatim: Money.format(item.priceCents))
                    .font(.subheadline)
                    .monospacedDigit()
            }
            Group {
                if count == 0 {
                    Text("No one yet").foregroundStyle(Theme.warning)
                } else if count > 1 {
                    Text("Shared by \(count)")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(people) { p in
                        let on = item.isAssigned(to: p.id)
                        Button {
                            item.toggle(p.id)
                            onTap()
                        } label: {
                            PersonBadge(initial: p.initial, colorIndex: p.colorIndex, size: 38, filled: on)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(verbatim: p.name))
                        .accessibilityValue(on ? Text("Had this") : Text("Did not have this"))
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .contextMenu {
            Button { item.assignedIDs = people.map(\.id); onTap() } label: {
                Label("Everyone", systemImage: "person.3.fill")
            }
            Button { item.assignedIDs = []; onTap() } label: {
                Label("No one", systemImage: "person.slash")
            }
        }
    }
}
