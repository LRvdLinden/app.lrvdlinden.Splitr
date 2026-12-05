import Foundation
import SwiftData

/// Eén plek voor de opslag: SwiftData, gedeeld via de App Group (widget) en
/// gesynchroniseerd via de eigen iCloud van de gebruiker (geen account, geen server).
enum SplitrStore {
    static let appGroup = "group.app.lrvdlinden.splitr"
    static let cloudContainer = "iCloud.app.lrvdlinden.splitr"
    static let schema = Schema([Bill.self, BillItem.self, Participant.self])

    enum Role { case app, watch, widget }

    static func makeContainer(_ role: Role) -> ModelContainer {
        for config in configurations(for: role) {
            if let container = try? ModelContainer(for: schema, configurations: config) {
                return container
            }
        }
        // Laatste redmiddel: in het geheugen, zodat de app altijd opent.
        let memory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try! ModelContainer(for: schema, configurations: memory)
    }

    private static func configurations(for role: Role) -> [ModelConfiguration] {
        switch role {
        case .app:
            return [
                ModelConfiguration(schema: schema, groupContainer: .identifier(appGroup),
                                   cloudKitDatabase: .private(cloudContainer)),
                ModelConfiguration(schema: schema, groupContainer: .identifier(appGroup),
                                   cloudKitDatabase: .none),
                ModelConfiguration(schema: schema, cloudKitDatabase: .none),
            ]
        case .watch:
            return [
                ModelConfiguration(schema: schema, cloudKitDatabase: .private(cloudContainer)),
                ModelConfiguration(schema: schema, cloudKitDatabase: .none),
            ]
        case .widget:
            return [
                ModelConfiguration(schema: schema, allowsSave: false, groupContainer: .identifier(appGroup),
                                   cloudKitDatabase: .none),
            ]
        }
    }
}

/// Bonnen die via de delen-extensie binnenkomen wachten hier tot de app opent.
enum ReceiptInbox {
    static var folder: URL? {
        guard let base = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: SplitrStore.appGroup) else { return nil }
        let url = base.appendingPathComponent("Inbox", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @discardableResult
    static func store(data: Data, fileExtension: String) throws -> URL {
        guard let folder else { throw CocoaError(.fileNoSuchFile) }
        let name = "receipt-\(Int(Date().timeIntervalSince1970))-\(UUID().uuidString.prefix(6)).\(fileExtension)"
        let url = folder.appendingPathComponent(name)
        try data.write(to: url, options: .atomic)
        return url
    }

    static func pending() -> [URL] {
        guard let folder,
              let files = try? FileManager.default.contentsOfDirectory(
                at: folder, includingPropertiesForKeys: [.creationDateKey]) else { return [] }
        return files.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    static func remove(_ url: URL) {
        try? FileManager.default.removeItem(at: url)
    }
}
