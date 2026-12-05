import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

extension Color {
    /// Kleur met een aparte waarde voor donkere modus (huisstijl LRvdLinden).
    init(light: UInt32, dark: UInt32) {
        func rgb(_ hex: UInt32) -> (CGFloat, CGFloat, CGFloat) {
            (CGFloat((hex >> 16) & 0xFF) / 255, CGFloat((hex >> 8) & 0xFF) / 255, CGFloat(hex & 0xFF) / 255)
        }
        let (lr, lg, lb) = rgb(light), (dr, dg, db) = rgb(dark)
        #if os(watchOS)
        // watchOS is altijd donker en kent geen dynamische UIColor.
        _ = (lr, lg, lb)
        self.init(red: dr, green: dg, blue: db)
        #elseif canImport(UIKit)
        self.init(UIColor { $0.userInterfaceStyle == .dark
            ? UIColor(red: dr, green: dg, blue: db, alpha: 1)
            : UIColor(red: lr, green: lg, blue: lb, alpha: 1) })
        #else
        self.init(NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(red: dr, green: dg, blue: db, alpha: 1)
                : NSColor(red: lr, green: lg, blue: lb, alpha: 1)
        })
        #endif
    }
}

/// Splitr-kleuren, gedeeld door app, Watch en widget.
enum SplitrColors {
    static let green = Color(light: 0x0F7A5C, dark: 0x3FBF94)
    static let deep = Color(light: 0x0B4D3B, dark: 0xE2F5EE)
    static let mint = Color(light: 0xE2F5EE, dark: 0x123B30)
    static let warning = Color(light: 0xA8471A, dark: 0xF59E6B)

    /// Persoonskleuren: wit op elke kleur haalt minimaal 4,5:1 contrast.
    static let people: [Color] = [
        Color(light: 0x0F7A5C, dark: 0x13866A),
        Color(light: 0xB4387A, dark: 0xB4387A),
        Color(light: 0x2B59C3, dark: 0x3463CF),
        Color(light: 0xB45309, dark: 0xB45309),
        Color(light: 0x6D28D9, dark: 0x7C3AED),
        Color(light: 0x0E7490, dark: 0x0E7490),
        Color(light: 0xBE123C, dark: 0xBE123C),
        Color(light: 0x4D7C0F, dark: 0x4D7C0F),
    ]

    static func person(_ index: Int) -> Color {
        people[((index % people.count) + people.count) % people.count]
    }
}
