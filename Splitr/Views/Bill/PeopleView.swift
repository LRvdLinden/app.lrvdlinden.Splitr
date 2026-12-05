import SwiftData
import SwiftUI

/// Stap 2: wie deden er mee?
struct PeopleView: View {
    @Bindable var bill: Bill
    var onNext: (() -> Void)?
    @Environment(\.modelContext) private var context
    @Query(sort: \Participant.createdAt, order: .reverse) private var earlier: [Participant]
    @State private var newName = ""
    @FocusState private var addFocused: Bool

    /// Namen van eerdere bonnen, als snelle keuze.
    private var suggestions: [String] {
        let current = Set(bill.sortedParticipants.map { $0.name.lowercased() })
        var seen = Set<String>()
        var result: [String] = []
        for p in earlier where !p.isMe {
            let name = p.name.trimmingCharacters(in: .whitespaces)
            let key = name.lowercased()
            guard !name.isEmpty, !current.contains(key), !seen.contains(key) else { continue }
            seen.insert(key)
            result.append(name)
            if result.count == 10 { break }
        }
        return result
    }

    var body: some View {
        List {
            Section {
                ForEach(bill.sortedParticipants) { person in
                    PersonEditRow(person: person)
                        .deleteDisabled(person.isMe)
                }
                .onDelete { offsets in
                    let people = bill.sortedParticipants
                    for i in offsets where !people[i].isMe {
                        let id = people[i].id
                        for item in bill.sortedItems where item.isAssigned(to: id) { item.toggle(id) }
                        context.delete(people[i])
                    }
                    try? context.save()
                }
            } header: {
                Text("Who joined?")
            } footer: {
                Text("Add everyone who shares this receipt. You are already on the list.")
            }

            Section {
                HStack {
                    TextField("Add a person", text: $newName)
                        .textContentType(.name)
                        .submitLabel(.done)
                        .focused($addFocused)
                        .onSubmit { add(newName); addFocused = true }
                    Button { add(newName) } label: {
                        Image(systemName: "plus.circle.fill").font(.title2)
                    }
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityLabel(Text("Add"))
                }
                if !suggestions.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(suggestions, id: \.self) { name in
                                Button { add(name) } label: {
                                    Label {
                                        Text(verbatim: name)
                                    } icon: {
                                        Image(systemName: "plus")
                                    }
                                    .font(.subheadline.weight(.semibold))
                                }
                                .buttonStyle(.bordered)
                                .buttonBorderShape(.capsule)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            } footer: {
                if !suggestions.isEmpty { Text("Tap a name from an earlier receipt to add it.") }
            }
        }
        .navigationTitle("People")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let onNext {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Next", action: onNext)
                        .disabled(bill.sortedParticipants.count < 2)
                }
            }
        }
        .sensoryFeedback(.success, trigger: bill.sortedParticipants.count)
    }

    private func add(_ raw: String) {
        let name = raw.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        let people = bill.sortedParticipants
        let used = Set(people.map(\.colorIndex))
        let color = (0..<SplitrColors.people.count).first { !used.contains($0) } ?? people.count
        let person = Participant(name: name, colorIndex: color, sortOrder: (people.last?.sortOrder ?? 0) + 1)
        context.insert(person)
        person.bill = bill
        try? context.save()
        newName = ""
    }
}

struct PersonEditRow: View {
    @Bindable var person: Participant

    var body: some View {
        HStack(spacing: 12) {
            PersonBadge(initial: person.initial, colorIndex: person.colorIndex)
            TextField("Name", text: $person.name)
            if person.isMe {
                Text("You")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
    }
}
