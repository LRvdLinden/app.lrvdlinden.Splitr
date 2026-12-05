import Foundation

/// Het aandeel van één deelnemer, in centen.
struct SplitShare: Equatable {
    var itemsCents: Int = 0
    var tipCents: Int = 0
    var totalCents: Int { itemsCents + tipCents }
}

/// Eerlijk verdelen in hele centen: de som van alle aandelen is altijd exact
/// het totaal. Gedeelde regels worden gelijk verdeeld; de fooi naar verhouding
/// van wat ieder had (grootste-rest-methode voor de laatste centen).
enum SplitMath {
    struct Line {
        let cents: Int
        let assigned: [UUID]
    }

    static func compute(items: [Line], people: [UUID], tipCents: Int) -> [UUID: SplitShare] {
        var result: [UUID: SplitShare] = [:]
        for p in people { result[p] = SplitShare() }
        let order = Dictionary(uniqueKeysWithValues: people.enumerated().map { ($1, $0) })

        // 1. Regels verdelen over wie ze had.
        var rotation = 0
        for line in items {
            let who = line.assigned
                .filter { order[$0] != nil }
                .sorted { order[$0]! < order[$1]! }
            guard !who.isEmpty else { continue }
            let parts = distribute(line.cents, weights: Array(repeating: 1, count: who.count), offset: rotation)
            rotation += 1
            for (i, p) in who.enumerated() { result[p]?.itemsCents += parts[i] }
        }

        // 2. Fooi naar verhouding van ieders regels.
        if tipCents != 0 {
            let weights = people.map { max(0, result[$0]?.itemsCents ?? 0) }
            if weights.reduce(0, +) > 0 {
                let parts = distribute(tipCents, weights: weights, offset: 0)
                for (i, p) in people.enumerated() { result[p]?.tipCents = parts[i] }
            }
        }
        return result
    }

    /// Verdeel `total` centen naar gewicht; restcenten gaan naar de grootste
    /// resten (bij gelijke rest: vanaf `offset`, zodat niet steeds dezelfde
    /// persoon de extra cent krijgt).
    static func distribute(_ total: Int, weights: [Int], offset: Int) -> [Int] {
        let sum = weights.reduce(0, +)
        guard sum > 0, !weights.isEmpty else { return weights.map { _ in 0 } }
        let sign = total < 0 ? -1 : 1
        let amount = abs(total)
        var base = weights.map { amount * $0 / sum }
        var rest = amount - base.reduce(0, +)
        let n = weights.count
        let remainders = weights.enumerated().map { (i, w) in (i, (amount * w) % sum) }
            .sorted { a, b in
                if a.1 != b.1 { return a.1 > b.1 }
                return (a.0 - offset + n) % n < (b.0 - offset + n) % n
            }
        var k = 0
        while rest > 0 {
            let idx = remainders[k % n].0
            if weights[idx] > 0 { base[idx] += 1; rest -= 1 }
            k += 1
        }
        return base.map { $0 * sign }
    }
}
