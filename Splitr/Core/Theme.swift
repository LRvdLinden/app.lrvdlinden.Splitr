import SwiftUI

/// Splitr-huisstijl. `Color(light:dark:)` staat in Shared/Palette.swift.
enum Theme {
    static let accent = SplitrColors.green
    static let mint = SplitrColors.mint
    static let deep = SplitrColors.deep
    static let warning = SplitrColors.warning
    static let cardRadius: CGFloat = 20
}

/// Automatisch / Licht / Donker.
enum AppearanceSetting: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: LocalizedStringKey {
        switch self { case .system: "Automatic"; case .light: "Light"; case .dark: "Dark" }
    }
    var colorScheme: ColorScheme? {
        switch self { case .system: nil; case .light: .light; case .dark: .dark }
    }
}

/// Vaste sleutels voor @AppStorage.
enum SettingsKey {
    static let appearance = "ui.appearance"
    static let onboardingDone = "onboarding.done"
    static let myName = "profile.name"
    static let payLink = "split.payLink"
    static let payApp = "split.payApp"
    static let perPersonLinks = "split.perPersonLinks"
    static let defaultTip = "split.defaultTip"
    static let reminderDays = "reminder.days"
    static let faceID = "security.faceID"
}

/// Vaste links van Splitr.
enum SplitrLinks {
    static let privacy = URL(string: "https://splitr.lrvdlinden.app/privacy")!
    static let support = URL(string: "https://splitr.lrvdlinden.app/support")!
    /// Tikkie in de App Store (als de app niet geïnstalleerd is).
    static let tikkieStore = URL(string: "https://apps.apple.com/nl/app/tikkie/id1112935685")!
    static let tikkieApp = URL(string: "tikkie://")!
}

/// Rond persoonsbolletje met initiaal.
struct PersonBadge: View {
    let initial: String
    let colorIndex: Int
    var size: CGFloat = 32
    var filled = true

    var body: some View {
        let color = SplitrColors.person(colorIndex)
        Text(verbatim: initial)
            .font(.system(size: size * 0.42, weight: .bold, design: .rounded))
            .foregroundStyle(filled ? .white : color)
            .frame(width: size, height: size)
            .background(filled ? color : Color.clear, in: Circle())
            .overlay(Circle().strokeBorder(color, lineWidth: filled ? 0 : 2))
            .accessibilityHidden(true)
    }
}

/// Een rij met een label links en een bedrag rechts.
struct AmountRow: View {
    let title: LocalizedStringKey
    let cents: Int
    var bold = false

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(verbatim: Money.format(cents))
                .monospacedDigit()
                .fontWeight(bold ? .bold : .regular)
        }
    }
}
