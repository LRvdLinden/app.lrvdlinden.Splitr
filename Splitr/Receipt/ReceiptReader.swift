import Foundation
import PDFKit
import UIKit
import Vision

/// Eén herkende regel van een bon.
struct ParsedLine: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var priceCents: Int
    var quantity: Int = 1
}

/// Resultaat van het uitlezen van een bon.
struct ParsedReceipt {
    var merchant: String?
    var date: Date?
    var lines: [ParsedLine] = []
    var totalCents: Int?

    var linesTotalCents: Int { lines.reduce(0) { $0 + $1.priceCents } }
    /// Klopt de som van de regels met het totaal op de bon?
    var matchesTotal: Bool? {
        guard let totalCents else { return nil }
        return totalCents == linesTotalCents
    }
}

enum ReceiptReaderError: LocalizedError {
    case unreadable
    var errorDescription: String? {
        String(localized: "This receipt could not be read. Try a sharper photo or add the lines yourself.")
    }
}

/// Leest bonnen volledig op het toestel: Vision-tekstherkenning voor foto's
/// en scans, en de tekstlaag van een PDF (met OCR als terugval).
enum ReceiptReader {
    static func read(images: [UIImage]) async throws -> ParsedReceipt {
        var all: [String] = []
        for image in images {
            guard let cg = image.cgImage else { continue }
            all += try await recognizeLines(in: cg, orientation: image.imageOrientation.cgOrientation)
        }
        guard !all.isEmpty else { throw ReceiptReaderError.unreadable }
        return ReceiptParser.parse(lines: all)
    }

    static func read(pdfAt url: URL) async throws -> ParsedReceipt {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        guard let doc = PDFDocument(url: url) else { throw ReceiptReaderError.unreadable }

        // 1. Digitale bon: gebruik de tekstlaag.
        if let text = doc.string {
            let lines = text.components(separatedBy: .newlines)
            let parsed = ReceiptParser.parse(lines: lines)
            if parsed.lines.count >= 1 { return parsed }
        }
        // 2. Gescande PDF: render de pagina's en herken de tekst.
        var images: [UIImage] = []
        for index in 0..<min(doc.pageCount, 4) {
            guard let page = doc.page(at: index) else { continue }
            let box = page.bounds(for: .mediaBox)
            let scale: CGFloat = 2.5
            let size = CGSize(width: box.width * scale, height: box.height * scale)
            let image = UIGraphicsImageRenderer(size: size).image { ctx in
                UIColor.white.setFill()
                ctx.fill(CGRect(origin: .zero, size: size))
                ctx.cgContext.translateBy(x: 0, y: size.height)
                ctx.cgContext.scaleBy(x: scale, y: -scale)
                page.draw(with: .mediaBox, to: ctx.cgContext)
            }
            images.append(image)
        }
        return try await read(images: images)
    }

    static func read(fileAt url: URL) async throws -> (ParsedReceipt, UIImage?) {
        if url.pathExtension.lowercased() == "pdf" {
            let parsed = try await read(pdfAt: url)
            return (parsed, thumbnail(ofPDF: url))
        }
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url), let image = UIImage(data: data) else {
            throw ReceiptReaderError.unreadable
        }
        return (try await read(images: [image]), image)
    }

    static func thumbnail(ofPDF url: URL) -> UIImage? {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        return PDFDocument(url: url)?.page(at: 0)?.thumbnail(of: CGSize(width: 1000, height: 1400), for: .mediaBox)
    }

    /// Herkent tekst en voegt stukjes op dezelfde hoogte samen tot één regel
    /// (op een bon staan naam en prijs vaak los van elkaar).
    static func recognizeLines(in image: CGImage, orientation: CGImagePropertyOrientation) async throws -> [String] {
        try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error { continuation.resume(throwing: error); return }
                let observations = (request.results as? [VNRecognizedTextObservation]) ?? []
                continuation.resume(returning: group(observations))
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false
            request.recognitionLanguages = ["nl-NL", "fr-FR", "en-US"]
            let handler = VNImageRequestHandler(cgImage: image, orientation: orientation)
            do { try handler.perform([request]) } catch { continuation.resume(throwing: error) }
        }
    }

    private static func group(_ observations: [VNRecognizedTextObservation]) -> [String] {
        struct Piece { let text: String; let box: CGRect }
        let pieces = observations.compactMap { obs -> Piece? in
            guard let text = obs.topCandidates(1).first?.string else { return nil }
            return Piece(text: text, box: obs.boundingBox)
        }.sorted { $0.box.midY > $1.box.midY }

        var rows: [[Piece]] = []
        for piece in pieces {
            if let last = rows.last, let ref = last.first,
               abs(ref.box.midY - piece.box.midY) < max(ref.box.height, piece.box.height) * 0.55 {
                rows[rows.count - 1].append(piece)
            } else {
                rows.append([piece])
            }
        }
        return rows.map { row in
            row.sorted { $0.box.minX < $1.box.minX }.map(\.text).joined(separator: "   ")
        }
    }
}

private extension UIImage.Orientation {
    var cgOrientation: CGImagePropertyOrientation {
        switch self {
        case .up: .up
        case .down: .down
        case .left: .left
        case .right: .right
        case .upMirrored: .upMirrored
        case .downMirrored: .downMirrored
        case .leftMirrored: .leftMirrored
        case .rightMirrored: .rightMirrored
        @unknown default: .up
        }
    }
}

/// Zet losse tekstregels om in bonregels. Werkt met Nederlandse, Belgische
/// (NL/FR) en Engelse bonnen.
enum ReceiptParser {
    private static let priceRegex = try! NSRegularExpression(
        pattern: #"(-?\s?\d{1,4}(?:[.\s]\d{3})*[.,]\d{2})\s*(?:EUR|€|[A-D]|\*)?\s*$"#)
    private static let quantityRegex = try! NSRegularExpression(
        pattern: #"^\s*(\d{1,3})\s*(?:x|X|×|st\.?|stk)\s+"#)
    private static let unitPriceRegex = try! NSRegularExpression(
        pattern: #"\s+\d{1,3}\s*[x×]\s*\d{1,4}[.,]\d{2}\s*$"#)
    private static let dateRegex = try! NSRegularExpression(
        pattern: #"\b(\d{1,2})[-/.](\d{1,2})[-/.](\d{2,4})\b"#)

    private static let totalRegex = wordRegex(["totaal", "total", "te betalen", "à payer", "a payer",
                                                "bedrag", "som", "montant"])
    private static let subtotalRegex = wordRegex(["subtotaal", "subtotal", "sous-total", "sous total"])
    private static let skipRegex = wordRegex(skipWords)
    private static let skipWords = [
        "subtotaal", "subtotal", "sous-total", "btw", "tva", "vat", "excl", "incl", "pin", "contant",
        "cash", "wisselgeld", "retour", "change", "maestro", "visa", "mastercard", "bancontact",
        "v pay", "vpay", "kaart", "card", "carte", "iban", "terminal", "transactie", "transaction",
        "autorisatie", "kassa", "kassier", "bon nr", "bonnr", "ticket", "tafel", "table", "gasten",
        "couverts", "tel", "kvk", "www", "http", "fooi", "tip", "pourboire", "betaald", "paid",
        "contactless", "apple pay", "google pay", "datum", "date", "tijd", "heure", "saldo",
    ]

    private static func wordRegex(_ words: [String]) -> NSRegularExpression {
        let alternatives = words.map(NSRegularExpression.escapedPattern(for:)).joined(separator: "|")
        return try! NSRegularExpression(pattern: "(?<![\\p{L}])(" + alternatives + ")(?![\\p{L}])",
                                        options: [.caseInsensitive])
    }

    private static func matches(_ regex: NSRegularExpression, _ text: String) -> Bool {
        regex.firstMatch(in: text, range: NSRange(location: 0, length: (text as NSString).length)) != nil
    }

    static func parse(lines raw: [String]) -> ParsedReceipt {
        var receipt = ParsedReceipt()
        let lines = raw.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }

        receipt.merchant = lines.prefix(4).first { line in
            line.contains(where: \.isLetter) && price(in: line) == nil
                && !matches(skipRegex, line) && line.count >= 3
        }
        receipt.date = lines.lazy.compactMap(date(in:)).first

        var totals: [Int] = []
        var reachedTotal = false
        for line in lines {
            guard let (cents, range) = price(in: line) else { continue }

            if matches(totalRegex, line) && !matches(subtotalRegex, line) {
                totals.append(cents)
                reachedTotal = true
                continue
            }
            if reachedTotal || matches(skipRegex, line) { continue }

            var name = String(line[..<range.lowerBound])
            var quantity = 1
            let ns = name as NSString
            if let m = quantityRegex.firstMatch(in: name, range: NSRange(location: 0, length: ns.length)),
               let q = Int(ns.substring(with: m.range(at: 1))) {
                quantity = q
                name = ns.substring(from: m.range.upperBound)
            }
            let ns2 = name as NSString
            if let m = unitPriceRegex.firstMatch(in: name, range: NSRange(location: 0, length: ns2.length)) {
                name = ns2.substring(to: m.range.location)
            }
            name = name.trimmingCharacters(in: CharacterSet.whitespaces.union(.punctuationCharacters))
            guard name.contains(where: \.isLetter), name.count >= 2 else { continue }
            receipt.lines.append(ParsedLine(name: name, priceCents: cents, quantity: max(1, quantity)))
        }
        // Het grootste "totaal" is meestal het eindbedrag.
        receipt.totalCents = totals.max()
        return receipt
    }

    static func price(in line: String) -> (Int, Range<String.Index>)? {
        let ns = line as NSString
        guard let m = priceRegex.firstMatch(in: line, range: NSRange(location: 0, length: ns.length)),
              let range = Range(m.range, in: line) else { return nil }
        let token = ns.substring(with: m.range(at: 1)).replacingOccurrences(of: " ", with: "")
        guard let cents = Money.parse(token) else { return nil }
        return (cents, range)
    }

    static func date(in line: String) -> Date? {
        let ns = line as NSString
        guard let m = dateRegex.firstMatch(in: line, range: NSRange(location: 0, length: ns.length)),
              let d = Int(ns.substring(with: m.range(at: 1))),
              let mo = Int(ns.substring(with: m.range(at: 2))),
              var y = Int(ns.substring(with: m.range(at: 3))),
              (1...31).contains(d), (1...12).contains(mo) else { return nil }
        if y < 100 { y += 2000 }
        return Calendar.current.date(from: DateComponents(year: y, month: mo, day: d, hour: 12))
    }
}
