import SwiftUI

/// Instellingen: app-specifiek → weergave → links → ontdekken → app-info.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.myName) private var myName = ""
    @AppStorage(SettingsKey.payLink) private var payLink = ""
    @AppStorage(SettingsKey.payApp) private var payApp = PayApp.tikkie.rawValue
    @AppStorage(SettingsKey.perPersonLinks) private var perPersonLinks = true
    @AppStorage(SettingsKey.defaultTip) private var defaultTip = 0
    @AppStorage(SettingsKey.reminderDays) private var reminderDays = 3
    @AppStorage(SettingsKey.faceID) private var faceID = false
    @AppStorage(SettingsKey.appearance) private var appearance: AppearanceSetting = .system
    @AppStorage(SettingsKey.onboardingDone) private var onboardingDone = true
    @State private var showWhatsNew = false
    @State private var faceIDTrigger = 0

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Your name", text: $myName)
                        .textContentType(.givenName)
                    TextField("Default payment link (optional)", text: $payLink)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("You")
                } footer: {
                    Text("Your name appears in the message to your group. A reusable payment link (for example from your bank) is filled in for every new receipt.")
                }

                Section {
                    Picker(selection: $payApp) {
                        ForEach(PayApp.allCases) { app in
                            VStack(alignment: .leading) {
                                Text(verbatim: app.name)
                                Text(app.subtitle).font(.caption).foregroundStyle(.secondary)
                            }
                            .tag(app.rawValue)
                        }
                    } label: {
                        Text("Payment app")
                    }
                    .pickerStyle(.navigationLink)
                    Toggle(isOn: $perPersonLinks) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Own link per person")
                            Text("So you can see who has paid").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Payment requests")
                } footer: {
                    Text("Splitr only opens the app and copies the amount. You make the request yourself; Splitr does not log in anywhere.")
                }

                Section {
                    Picker("Default tip", selection: $defaultTip) {
                        Text("None").tag(0)
                        ForEach([5, 10, 15], id: \.self) { Text(verbatim: "\($0)%").tag($0) }
                    }
                    Picker("Reminder", selection: $reminderDays) {
                        Text("Off").tag(0)
                        Text("After 1 day").tag(1)
                        Text("After 3 days").tag(3)
                        Text("After 7 days").tag(7)
                    }
                } header: {
                    Text("Splitting")
                } footer: {
                    Text("Used for every new receipt; you can change it per receipt.")
                }

                if AppLock.canAuthenticate {
                    Section {
                        Toggle(AppLock.biometryName, isOn: Binding(
                            get: { faceID },
                            set: { newValue in
                                if newValue {
                                    Task {
                                        if await AppLock.confirmEnable() {
                                            faceID = true
                                            faceIDTrigger += 1
                                        }
                                    }
                                } else {
                                    faceID = false
                                }
                            }))
                    } header: {
                        Text("Security")
                    } footer: {
                        Text("Splitr asks to unlock every time you open it.")
                    }
                }

                Section("Appearance") {
                    Picker("Appearance", selection: $appearance) {
                        ForEach(AppearanceSetting.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    Link(destination: SplitrLinks.privacy) {
                        Label("Privacy policy", systemImage: "hand.raised")
                    }
                    Link(destination: SplitrLinks.support) {
                        Label("Support", systemImage: "questionmark.circle")
                    }
                    Button { showWhatsNew = true } label: {
                        Label("What's new", systemImage: "sparkles")
                    }
                    Button {
                        dismiss()
                        Task {
                            try? await Task.sleep(for: .milliseconds(400))
                            onboardingDone = false
                        }
                    } label: {
                        Label("Show the welcome screen", systemImage: "hand.wave")
                    }
                }

                Section(MoreAppsText.current.section) {
                    MoreAppsCard()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }

                Section {
                    AppInfoFooter()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sensoryFeedback(.success, trigger: faceIDTrigger)
            .sheet(isPresented: $showWhatsNew) { WhatsNewView() }
        }
    }
}

struct WhatsNewView: View {
    @Environment(\.dismiss) private var dismiss
    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }

    private let items: [(String, LocalizedStringKey, LocalizedStringKey)] = [
        ("photo.on.rectangle", "Receipt as picture with dots",
         "Share in WhatsApp now sends the receipt as a picture with coloured dots per line; Share via mail adds the receipt as a PDF attachment."),
        ("trash", "Delete receipts and people",
         "Swipe a receipt to delete it, delete it from its detail screen, or remove someone from one or all receipts."),
        ("link", "A payment link per person",
         "Make a Tikkie or bank request for each person. Splitr copies the amount, recognises the link when you come back and puts everyone's own link in the message."),
        ("chart.pie.fill", "Dashboard",
         "See at a glance what is still open, what you have received and who still has to pay you, across all receipts."),
        ("person.crop.circle.badge.checkmark", "Per person",
         "Open someone to see their receipts, tick everything off at once or send a reminder in WhatsApp."),
        ("doc.text.viewfinder", "Scan, photo or PDF",
         "Scan a paper receipt or open a photo or PDF of an online receipt. Everything is read on your phone."),
        ("person.3.fill", "Fair splitting",
         "Tap who had what. Shared lines are split equally and the tip in proportion, down to the cent."),
        ("paperplane.fill", "Share with your group",
         "A ready-made message with your Tikkie or payment link for WhatsApp or any other app."),
        ("checkmark.circle.fill", "Keep track of who paid",
         "Tick off payments, get a reminder and see everything on your Apple Watch and in the widget."),
        ("icloud.fill", "Synced via iCloud",
         "Your receipts are on all your devices, without an account."),
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(items, id: \.0) { symbol, title, text in
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: symbol)
                                .font(.title2)
                                .foregroundStyle(Theme.accent)
                                .frame(width: 32)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(title).font(.headline)
                                Text(text).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } header: {
                    Text("Version \(version)")
                }
            }
            .navigationTitle("What's new")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
