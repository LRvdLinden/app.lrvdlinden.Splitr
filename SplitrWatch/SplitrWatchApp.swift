import SwiftData
import SwiftUI

/// Apple Watch: wie moet je nog betalen? Afvinken gaat via iCloud naar je iPhone.
@main
struct SplitrWatchApp: App {
    private let container = SplitrStore.makeContainer(.watch)

    var body: some Scene {
        WindowGroup {
            WatchHomeView()
        }
        .modelContainer(container)
    }
}

struct WatchHomeView: View {
    @Query(filter: #Predicate<Bill> { $0.isFinished }, sort: \Bill.date, order: .reverse)
    private var bills: [Bill]

    private var openBills: [Bill] { bills.filter { $0.outstandingCents > 0 } }
    private var total: Int { openBills.reduce(0) { $0 + $1.outstandingCents } }

    var body: some View {
        NavigationStack {
            List {
                if openBills.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.largeTitle)
                            .foregroundStyle(SplitrColors.green)
                        Text("Everyone has paid")
                            .font(.headline)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                } else {
                    Section {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Still to receive")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            Text(verbatim: Money.format(total))
                                .font(.title2.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(SplitrColors.green)
                        }
                    }
                    ForEach(openBills) { bill in
                        NavigationLink {
                            WatchBillView(bill: bill)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: bill.displayTitle).font(.headline).lineLimit(1)
                                Text(verbatim: Money.format(bill.outstandingCents))
                                    .font(.subheadline)
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle(Text(verbatim: "Splitr"))
        }
    }
}

struct WatchBillView: View {
    let bill: Bill
    @Environment(\.modelContext) private var context
    @State private var trigger = 0

    var body: some View {
        let shares = bill.shares
        List {
            ForEach(bill.sortedParticipants.filter { !$0.isMe }) { person in
                Button {
                    person.setPaid(!person.isPaid)
                    try? context.save()
                    trigger += 1
                } label: {
                    HStack {
                        Circle()
                            .fill(SplitrColors.person(person.colorIndex))
                            .frame(width: 22, height: 22)
                            .overlay(Text(verbatim: person.initial).font(.caption2.bold()).foregroundStyle(.white))
                        VStack(alignment: .leading) {
                            Text(verbatim: person.name).lineLimit(1)
                            Text(verbatim: Money.format(shares[person.id]?.totalCents ?? 0))
                                .font(.footnote)
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: person.isPaid ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(person.isPaid ? SplitrColors.green : Color.secondary)
                    }
                }
                .accessibilityLabel(Text(verbatim: person.name))
                .accessibilityValue(person.isPaid ? Text("Has paid") : Text("Still has to pay you"))
            }
        }
        .navigationTitle(Text(verbatim: bill.displayTitle))
        .sensoryFeedback(.success, trigger: trigger)
    }
}
