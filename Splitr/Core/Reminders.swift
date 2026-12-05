import Foundation
import UserNotifications

/// Lokale herinneringen ("Mark moet je nog €31,75 voor Trattoria Bella").
/// Er gaat niets naar een server; toestemming wordt pas gevraagd als je een
/// herinnering aanzet.
enum Reminders {
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return true
        case .denied: return false
        default:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        }
    }

    static func identifier(_ participant: Participant) -> String { "reminder-\(participant.id.uuidString)" }

    /// Plant (opnieuw) herinneringen voor iedereen die nog moet betalen.
    static func schedule(for bill: Bill) {
        let center = UNUserNotificationCenter.current()
        let people = bill.sortedParticipants.filter { !$0.isMe }
        center.removePendingNotificationRequests(withIdentifiers: people.map(identifier))
        guard bill.reminderDays > 0, bill.isFinished else { return }

        let shares = bill.shares
        let fireDate = Calendar.current.date(byAdding: .day, value: bill.reminderDays, to: .now) ?? .now
        var components = Calendar.current.dateComponents([.year, .month, .day], from: fireDate)
        components.hour = 19
        components.minute = 0

        for person in people where !person.isPaid {
            let amount = shares[person.id]?.totalCents ?? 0
            guard amount > 0 else { continue }
            let content = UNMutableNotificationContent()
            content.title = String(localized: "Not paid yet")
            content.body = String(localized: "\(person.name) still owes you \(Money.plain(amount)) for \(bill.displayTitle).")
            content.sound = .default
            content.userInfo = ["bill": bill.id.uuidString]
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            center.add(UNNotificationRequest(identifier: identifier(person), content: content, trigger: trigger))
        }
    }

    static func cancel(for participant: Participant) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier(participant)])
    }

    static func cancelAll(for bill: Bill) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: bill.sortedParticipants.map(identifier))
    }
}
