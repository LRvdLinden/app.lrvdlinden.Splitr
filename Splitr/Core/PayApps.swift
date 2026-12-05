import SwiftUI
import UIKit

/// De app waarmee je zelf een betaalverzoek maakt. Splitr opent die app alleen
/// en kopieert het bedrag; er is geen koppeling en Splitr logt nergens in.
enum PayApp: String, CaseIterable, Identifiable {
    case tikkie, ing, rabobank, abnamro, bunq, kbc, belfius, other

    var id: String { rawValue }

    /// Merknamen worden niet vertaald.
    var name: String {
        switch self {
        case .tikkie: "Tikkie"
        case .ing: "ING"
        case .rabobank: "Rabobank"
        case .abnamro: "ABN AMRO"
        case .bunq: "bunq"
        case .kbc: "KBC"
        case .belfius: "Belfius"
        case .other: String(localized: "Other app or link")
        }
    }

    var subtitle: LocalizedStringKey {
        switch self {
        case .tikkie: "Netherlands, works with every bank"
        case .ing: "Payment request in the ING app"
        case .rabobank: "Payment request in the Rabo App"
        case .abnamro: "Payment request in the ABN AMRO app"
        case .bunq: "Payment request in the bunq app"
        case .kbc: "Belgium, payment request in KBC Mobile"
        case .belfius: "Belgium, payment request in Belfius Mobile"
        case .other: "For example Wero or your own payment link"
        }
    }

    /// Directe link naar de app (alleen waar die vaststaat).
    private var appURL: URL? {
        switch self {
        case .tikkie: URL(string: "tikkie://")
        default: nil
        }
    }

    /// App Store-pagina; met de app geïnstalleerd toont die "Open".
    private var storeURL: URL? {
        let id: String? = switch self {
        case .tikkie: "1112935685"
        case .ing: "474495017"
        case .rabobank: "346790636"
        case .abnamro: "439728011"
        case .bunq: "1021178150"
        case .kbc: "458066754"
        case .belfius: "572835707"
        case .other: nil
        }
        return id.flatMap { URL(string: "https://apps.apple.com/app/id\($0)") }
    }

    var canOpen: Bool { self != .other }

    func open(with openURL: OpenURLAction) {
        if let appURL {
            openURL(appURL) { accepted in
                if !accepted, let storeURL { openURL(storeURL) }
            }
        } else if let storeURL {
            openURL(storeURL)
        }
    }

    static var current: PayApp {
        PayApp(rawValue: UserDefaults.standard.string(forKey: SettingsKey.payApp) ?? "") ?? .tikkie
    }

    static var perPersonLinks: Bool {
        UserDefaults.standard.object(forKey: SettingsKey.perPersonLinks) as? Bool ?? true
    }
}

/// Zoekt een betaallink in geplakte tekst.
enum PayLinkParser {
    static func link(in text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        else { return nil }
        let range = NSRange(trimmed.startIndex..., in: trimmed)
        let match = detector.matches(in: trimmed, range: range).first { result in
            guard let scheme = result.url?.scheme?.lowercased() else { return false }
            return scheme == "https" || scheme == "http"
        }
        return match?.url?.absoluteString
    }
}

/// Onthoudt voor wie je net een betaalverzoek maakt, zodat Splitr bij
/// terugkomst kan voorstellen de link bij die persoon te zetten.
@Observable
final class PaymentRequestTracker {
    private(set) var pendingID: UUID?
    private var changeCount = 0
    /// Er staat (waarschijnlijk) een nieuwe link op het klembord.
    var linkReady = false

    func start(for person: Participant, amountCents: Int) {
        UIPasteboard.general.string = Money.editString(amountCents)
        changeCount = UIPasteboard.general.changeCount
        pendingID = person.id
        linkReady = false
    }

    func clear() {
        pendingID = nil
        linkReady = false
    }

    /// Kijkt zonder iOS-vraag of er een nieuwe link op het klembord staat.
    func check() {
        guard pendingID != nil else { return }
        let board = UIPasteboard.general
        guard board.changeCount != changeCount else { return }
        Task { @MainActor [weak self] in
            let key: PartialKeyPath<UIPasteboard.DetectedValues> = \.probableWebURL
            let found = (try? await board.detectedPatterns(for: [key]))?.contains(key) ?? false
            self?.linkReady = found
        }
    }
}
