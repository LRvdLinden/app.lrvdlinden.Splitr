import SwiftData
import SwiftUI

/// Verwijderen van bonnen en van personen uit een bon, op één plek.
enum Deletion {
    /// Verwijdert de hele bon, met regels, personen en herinneringen.
    @MainActor
    static func delete(_ bill: Bill, in context: ModelContext) {
        Reminders.cancelAll(for: bill)
        context.delete(bill)
        try? context.save()
        AppModel.refreshWidgets()
    }

    /// Haalt iemand uit één bon. Wat alleen deze persoon had, komt weer
    /// op "nog niet toegewezen"; gedeelde regels worden over de rest verdeeld.
    @MainActor
    static func remove(_ person: Participant, from bill: Bill, in context: ModelContext) {
        guard !person.isMe else { return }
        let id = person.id
        for item in bill.sortedItems where item.isAssigned(to: id) { item.toggle(id) }
        Reminders.cancel(for: person)
        context.delete(person)
        try? context.save()
        Reminders.schedule(for: bill)
        AppModel.refreshWidgets()
    }
}

extension View {
    /// Vraagt bevestiging voordat een bon wordt verwijderd.
    func confirmDeleteBill(_ bill: Binding<Bill?>, context: ModelContext,
                           onDeleted: @escaping () -> Void = {}) -> some View {
        confirmationDialog("Delete this receipt?", isPresented: Binding(
            get: { bill.wrappedValue != nil }, set: { if !$0 { bill.wrappedValue = nil } }),
                           titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let target = bill.wrappedValue {
                    Deletion.delete(target, in: context)
                    onDeleted()
                }
                bill.wrappedValue = nil
            }
        } message: {
            Text("The split and who has paid will be removed from all your devices.")
        }
    }
}
