import Foundation

/// Bedragen in euro, intern als hele centen.
enum Money {
    static func format(_ cents: Int, locale: Locale = .current) -> String {
        let value = Decimal(cents) / 100
        return value.formatted(.currency(code: "EUR").locale(locale))
    }

    /// Kort voor berichten: "€23,40" (Nederlandse notatie, ook voor NL/BE-groepen).
    static func plain(_ cents: Int) -> String {
        let sign = cents < 0 ? "-" : ""
        let a = abs(cents)
        return "\(sign)€\(a / 100),\(String(format: "%02d", a % 100))"
    }

    /// "23,40", "23.40", "€ 23,40", "1.234,56" → centen.
    static func parse(_ text: String) -> Int? {
        var s = text.replacingOccurrences(of: "€", with: "")
            .replacingOccurrences(of: "EUR", with: "", options: .caseInsensitive)
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: " ", with: "")
        guard !s.isEmpty else { return nil }
        let negative = s.hasPrefix("-")
        if negative { s.removeFirst() }
        // Laatste scheidingsteken is het decimaalteken als er 1–2 cijfers na komen.
        if let sep = s.lastIndex(where: { $0 == "," || $0 == "." }) {
            let decimals = s[s.index(after: sep)...]
            var whole = String(s[..<sep])
            whole.removeAll { $0 == "," || $0 == "." }
            if decimals.count <= 2, decimals.allSatisfy(\.isNumber), whole.allSatisfy(\.isNumber) {
                let d = decimals.count == 1 ? decimals + "0" : String(decimals)
                guard let w = Int(whole.isEmpty ? "0" : whole), let c = Int(d.isEmpty ? "0" : d) else { return nil }
                return (w * 100 + c) * (negative ? -1 : 1)
            }
            s.removeAll { $0 == "," || $0 == "." }
        }
        guard s.allSatisfy(\.isNumber), let w = Int(s) else { return nil }
        return w * 100 * (negative ? -1 : 1)
    }

    /// Invoerveld-tekst zonder valutateken: "23,40".
    static func editString(_ cents: Int) -> String {
        let sign = cents < 0 ? "-" : ""
        let a = abs(cents)
        return "\(sign)\(a / 100),\(String(format: "%02d", a % 100))"
    }
}
