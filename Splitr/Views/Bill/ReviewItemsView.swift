import SwiftData
import SwiftUI

/// Stap 1: herkende regels controleren, aanpassen of toevoegen.
struct ReviewItemsView: View {
    @Bindable var bill: Bill
    var onNext: (() -> Void)?
    @Environment(\.modelContext) private var context
    @State private var showReceipt = false
    @State private var receiptTotalText = ""

    var body: some View {
        List {
            Section {
                TextField("Restaurant or shop", text: $bill.title)
                    .font(.headline)
                DatePicker("Date", selection: $bill.date, displayedComponents: .date)
                if bill.receiptImage != nil {
                    Button { showReceipt = true } label: {
                        Label("View receipt", systemImage: "doc.text.image")
                    }
                }
            }

            Section {
                ForEach(bill.sortedItems) { item in
                    ItemEditRow(item: item)
                }
                .onDelete { offsets in
                    let items = bill.sortedItems
                    for i in offsets { context.delete(items[i]) }
                    try? context.save()
                }
                Button {
                    let item = BillItem(name: "", priceCents: 0, sortOrder: (bill.sortedItems.last?.sortOrder ?? -1) + 1)
                    context.insert(item)
                    item.bill = bill
                } label: {
                    Label("Add line", systemImage: "plus.circle.fill")
                }
            } header: {
                Text("Lines")
            } footer: {
                Text("Swipe left on a line to delete it. Prices include VAT, just like on the receipt.")
            }

            Section {
                HStack {
                    Text("Total on receipt")
                    Spacer()
                    TextField("Optional", text: $receiptTotalText)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        .frame(maxWidth: 120)
                        .onChange(of: receiptTotalText) { _, text in
                            bill.receiptTotalCents = Money.parse(text) ?? 0
                        }
                }
            } footer: {
                TotalCheck(bill: bill)
            }
        }
        .navigationTitle("Check the lines")
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            if bill.receiptTotalCents != 0 { receiptTotalText = Money.editString(bill.receiptTotalCents) }
        }
        .toolbar {
            if let onNext {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Next", action: onNext)
                        .disabled(bill.sortedItems.isEmpty)
                }
            }
        }
        .sheet(isPresented: $showReceipt) { ReceiptImageView(data: bill.receiptImage) }
    }
}

/// "Opgeteld €65,75 · klopt met de bon" of een waarschuwing.
struct TotalCheck: View {
    let bill: Bill

    var body: some View {
        let sum = bill.itemsTotalCents
        let receipt = bill.receiptTotalCents
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            if receipt == 0 {
                Text("Adds up to \(Money.format(sum))")
            } else if receipt == sum {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.accent)
                Text("Adds up to \(Money.format(sum)) · matches the receipt")
            } else {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Theme.warning)
                Text("Adds up to \(Money.format(sum)), but the receipt says \(Money.format(receipt)). Check the lines.")
            }
        }
        .font(.footnote)
    }
}

/// Eén bewerkbare regel: naam en prijs.
struct ItemEditRow: View {
    @Bindable var item: BillItem
    @State private var priceText = ""
    @FocusState private var priceFocused: Bool

    var body: some View {
        HStack(spacing: 10) {
            if item.quantity > 1 {
                Text(verbatim: "\(item.quantity)×")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            TextField("Description", text: $item.name)
            TextField("0,00", text: $priceText)
                .keyboardType(.numbersAndPunctuation)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(width: 92)
                .focused($priceFocused)
                .onChange(of: priceText) { _, text in
                    if let cents = Money.parse(text) { item.priceCents = cents }
                }
                .onChange(of: priceFocused) { _, focused in
                    if !focused { priceText = Money.editString(item.priceCents) }
                }
                .accessibilityLabel(Text("Price"))
        }
        .onAppear { priceText = Money.editString(item.priceCents) }
    }
}

/// De bewaarde foto van de bon, te zoomen.
struct ReceiptImageView: View {
    let data: Data?
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1

    var body: some View {
        NavigationStack {
            Group {
                if let data, let image = UIImage(data: data) {
                    ScrollView([.horizontal, .vertical]) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .containerRelativeFrame(.horizontal) { width, _ in width * scale }
                            .gesture(MagnifyGesture().onChanged { scale = min(4, max(1, $0.magnification)) })
                            .accessibilityLabel(Text("Receipt"))
                    }
                } else {
                    ContentUnavailableView("No photo of this receipt", systemImage: "doc.text")
                }
            }
            .navigationTitle("Receipt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
