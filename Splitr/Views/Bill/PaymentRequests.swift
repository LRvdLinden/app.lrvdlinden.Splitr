import SwiftData
import SwiftUI

/// Eén regel in "Betaalverzoek per persoon".
struct PaymentRequestRow: View {
    let person: Participant
    let cents: Int
    let app: PayApp
    let action: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            PersonBadge(initial: person.initial, colorIndex: person.colorIndex)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(verbatim: person.name).font(.body.weight(.semibold))
                    Text(verbatim: Money.format(cents)).font(.body.weight(.heavy)).monospacedDigit()
                }
                Group {
                    if person.isPaid {
                        Text("Has paid").foregroundStyle(Theme.accent)
                    } else if person.hasOwnPayLink {
                        Label {
                            Text(verbatim: Self.shortLink(person.payLink))
                        } icon: {
                            Image(systemName: "checkmark")
                        }
                        .foregroundStyle(Theme.accent)
                    } else {
                        Text("No link yet").foregroundStyle(Theme.warning)
                    }
                }
                .font(.caption)
                .lineLimit(1)
            }
            Spacer(minLength: 8)
            if !person.isPaid {
                Button(action: action) {
                    Group {
                        if person.hasOwnPayLink {
                            Text("Change")
                        } else if app == .tikkie {
                            Text("Make Tikkie")
                        } else {
                            Text("Request")
                        }
                    }
                    .font(.subheadline.weight(.bold))
                    .padding(.horizontal, 14)
                    .frame(height: 36)
                }
                .buttonStyle(.plain)
                .foregroundStyle(person.hasOwnPayLink ? Theme.deep : .white)
                .background(person.hasOwnPayLink ? Color.clear : Theme.accent, in: Capsule())
                .overlay(Capsule().strokeBorder(person.hasOwnPayLink ? Theme.accent.opacity(0.35) : .clear, lineWidth: 1.5))
            }
        }
        .padding(.vertical, 2)
    }

    /// "tikkie.me/pay/7Hq2…"
    static func shortLink(_ link: String) -> String {
        var s = link.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["https://", "http://", "www."] where s.hasPrefix(prefix) { s.removeFirst(prefix.count) }
        return s.count > 26 ? String(s.prefix(25)) + "…" : s
    }
}

/// Sheet: bedrag is gekopieerd, open de betaalapp, kom terug met de link.
struct PaymentRequestSheet: View {
    @Bindable var person: Participant
    let bill: Bill
    let cents: Int
    let tracker: PaymentRequestTracker

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.modelContext) private var context
    @AppStorage(SettingsKey.payApp) private var payAppRaw = PayApp.tikkie.rawValue
    @State private var descriptionCopied = false
    @State private var amountCopied = false

    private var app: PayApp { PayApp(rawValue: payAppRaw) ?? .tikkie }
    private var requestDescription: String { "\(bill.displayTitle) – \(person.name)" }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 6) {
                        PersonBadge(initial: person.initial, colorIndex: person.colorIndex, size: 40)
                        Text("For \(person.name)").font(.subheadline.weight(.semibold))
                        Text(verbatim: Money.format(cents))
                            .font(.system(size: 40, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                        Text(verbatim: bill.displayTitle).font(.subheadline).foregroundStyle(.secondary)
                        if amountCopied {
                            Label("Amount copied", systemImage: "checkmark")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Theme.deep)
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(Theme.mint, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .accessibilityElement(children: .combine)
                }

                if app.canOpen {
                    Section {
                        StepRow(number: 1, title: Text("Open \(app.name)"),
                                text: Text("Paste the amount; copy the description below if you like."))
                        StepRow(number: 2, title: Text("Copy the link of the request"),
                                text: Text("Do not send it to \(person.name) yourself; Splitr puts it in the message."))
                        StepRow(number: 3, title: Text("Come back to Splitr"),
                                text: Text("The link is recognised and placed with \(person.name)."))
                    }
                } else {
                    Section {
                        Text("Make a payment request in your own app for this amount, copy the link and paste it below.")
                            .font(.subheadline)
                    }
                }

                Section {
                    Button {
                        UIPasteboard.general.string = requestDescription
                        descriptionCopied = true
                    } label: {
                        LabeledContent {
                            Image(systemName: descriptionCopied ? "checkmark" : "doc.on.doc")
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Description").font(.caption).foregroundStyle(.secondary)
                                Text(verbatim: requestDescription).foregroundStyle(.primary)
                            }
                        }
                    }
                    TextField("Payment link for \(person.name)", text: $person.payLink, axis: .vertical)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    PasteButton(payloadType: String.self) { strings in
                        Task { @MainActor in
                            if let link = strings.lazy.compactMap(PayLinkParser.link(in:)).first {
                                person.payLink = link
                                try? context.save()
                                tracker.clear()
                            }
                        }
                    }
                    .labelStyle(.titleAndIcon)
                    if person.hasOwnPayLink {
                        Button("Remove link", role: .destructive) { person.payLink = "" }
                    }
                } header: {
                    Text("Link")
                }
            }
            .safeAreaInset(edge: .bottom) {
                if app.canOpen {
                    Button {
                        tracker.start(for: person, amountCents: cents)
                        dismiss()
                        app.open(with: openURL)
                    } label: {
                        Text("Open \(app.name)")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.roundedRectangle(radius: 16))
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                    .background(.bar)
                }
            }
            .navigationTitle("Payment request")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { try? context.save(); dismiss() }.fontWeight(.semibold)
                }
            }
            .onAppear {
                UIPasteboard.general.string = Money.editString(cents)
                amountCopied = true
            }
            .onChange(of: descriptionCopied) { _, value in
                guard value else { return }
                Task { try? await Task.sleep(for: .seconds(2)); descriptionCopied = false }
            }
        }
        .presentationDetents([.large])
    }
}

private struct StepRow: View {
    let number: Int
    let title: Text
    let text: Text

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(verbatim: "\(number)")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.deep)
                .frame(width: 26, height: 26)
                .background(Theme.mint, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                title.font(.body.weight(.semibold))
                text.font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

/// Melding na terugkomst uit de betaalapp.
struct LinkFoundBanner: View {
    let people: [(Participant, Int)]
    let initialID: UUID?
    let assign: (Participant, String) -> Void
    let dismiss: () -> Void

    @State private var targetID: UUID?

    private var target: (Participant, Int)? {
        let id = targetID ?? initialID
        return people.first { $0.0.id == id } ?? people.first
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "link")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.deep)
                    .frame(width: 36, height: 36)
                    .background(Theme.mint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Link on the clipboard").font(.headline)
                    if let target {
                        Text("Use it for \(target.0.name) (\(Money.format(target.1)))?")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                Button(action: dismiss) {
                    Image(systemName: "xmark").font(.footnote.weight(.bold)).foregroundStyle(.secondary)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Close"))
            }
            HStack(spacing: 10) {
                if people.count > 1 {
                    Menu {
                        ForEach(people, id: \.0.id) { person, _ in
                            Button(person.name) { targetID = person.id }
                        }
                    } label: {
                        Text("Other person")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Theme.accent.opacity(0.35), lineWidth: 1.5))
                    }
                }
                PasteButton(payloadType: String.self) { strings in
                    Task { @MainActor in
                        guard let target,
                              let link = strings.lazy.compactMap(PayLinkParser.link(in:)).first else { return }
                        assign(target.0, link)
                    }
                }
                .labelStyle(.titleAndIcon)
                .buttonBorderShape(.roundedRectangle(radius: 14))
                .tint(Theme.accent)
                .frame(maxWidth: .infinity)
            }
            Text("Paste places the link with the chosen person. iOS does not ask for permission with this button.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.accent, lineWidth: 2))
    }
}
