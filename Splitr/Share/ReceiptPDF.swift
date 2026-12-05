import UIKit

/// De bon als A4-PDF voor de mail: regels met puntjes, wie welk puntje is
/// en per persoon een aanklikbare betaallink. Lange bonnen lopen door op
/// een volgende pagina.
enum ReceiptPDF {
    private static let page = CGRect(x: 0, y: 0, width: 595.2, height: 841.8)
    private static let margin: CGFloat = 48

    private static let green = UIColor(red: 15 / 255, green: 122 / 255, blue: 92 / 255, alpha: 1)
    private static let mint = UIColor(red: 217 / 255, green: 247 / 255, blue: 230 / 255, alpha: 1)
    private static let ink = UIColor(red: 22 / 255, green: 24 / 255, blue: 27 / 255, alpha: 1)
    private static let muted = UIColor(red: 85 / 255, green: 90 / 255, blue: 97 / 255, alpha: 1)
    private static let rule = UIColor(red: 216 / 255, green: 222 / 255, blue: 217 / 255, alpha: 1)

    static func make(_ data: ReceiptShareData) -> Data {
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: data.fileStem,
            kCGPDFContextCreator as String: "Splitr",
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: page, format: format)
        return renderer.pdfData { ctx in
            var y: CGFloat = 0
            let left = margin, right = page.width - margin, width = right - left

            func newPage() {
                ctx.beginPage()
                y = margin
                header()
            }
            func ensure(_ height: CGFloat) {
                if y + height > page.height - margin - 30 { newPage() }
            }
            func header() {
                if let icon = UIImage(named: "AppIconDisplay") {
                    let r = CGRect(x: left, y: y, width: 26, height: 26)
                    UIBezierPath(roundedRect: r, cornerRadius: 6).addClip()
                    icon.draw(in: r)
                    ctx.cgContext.resetClip()
                }
                draw("Splitr", font: .systemFont(ofSize: 17, weight: .heavy), color: green, at: CGPoint(x: left + 34, y: y + 3))
                let sub = String(localized: "Split of the bill")
                drawRight(sub, font: .systemFont(ofSize: 10), color: muted, right: right, y: y + 7)
                y += 36
                green.setFill()
                UIRectFill(CGRect(x: left, y: y, width: width, height: 2))
                y += 18
            }

            // Helpers
            func amountRow(_ label: String, _ value: String, _ color: UIColor, _ font: UIFont) {
                draw(label, font: font, color: color, at: CGPoint(x: left, y: y))
                drawRight(value, font: font, color: color, right: right, y: y)
                y += font.lineHeight + 6
            }
            func dot(_ person: ReceiptShareData.Person, center: CGPoint, size: CGFloat) {
                person.uiColor.setFill()
                UIBezierPath(ovalIn: CGRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size)).fill()
                let font = UIFont.systemFont(ofSize: size * (person.label.count > 1 ? 0.4 : 0.52), weight: .bold)
                let text = NSAttributedString(string: person.label, attributes: [.font: font, .foregroundColor: UIColor.white])
                let s = text.size()
                text.draw(at: CGPoint(x: center.x - s.width / 2, y: center.y - s.height / 2))
            }
            func dashed(y: CGFloat, from x0: CGFloat, to x1: CGFloat) {
                let path = UIBezierPath()
                path.move(to: CGPoint(x: x0, y: y))
                path.addLine(to: CGPoint(x: x1, y: y))
                path.lineWidth = 0.6
                path.setLineDash([2, 2], count: 2, phase: 0)
                rule.setStroke()
                path.stroke()
            }

            newPage()

            // Titel
            draw(data.title, font: .systemFont(ofSize: 24, weight: .heavy), color: ink, at: CGPoint(x: left, y: y))
            y += 32
            let count = data.people.count
            draw("\(data.dateText), \(String(localized: "\(count) people"))", font: .systemFont(ofSize: 11), color: muted, at: CGPoint(x: left, y: y))
            y += 28

            // Regels
            draw(String(localized: "Receipt"), font: .systemFont(ofSize: 10, weight: .semibold), color: muted, at: CGPoint(x: left, y: y))
            y += 18
            let lineFont = UIFont.systemFont(ofSize: 11)
            let priceWidth: CGFloat = 60
            for line in data.lines {
                let dotsWidth = CGFloat(line.people.count) * 17
                let nameWidth = width - priceWidth - dotsWidth - 12
                let nameHeight = height(of: line.name, font: lineFont, width: nameWidth)
                let rowHeight = max(16, nameHeight) + 10
                ensure(rowHeight)
                drawWrapped(line.name, font: lineFont, color: ink, rect: CGRect(x: left, y: y + 5, width: nameWidth, height: nameHeight + 2))
                var x = right - priceWidth - dotsWidth
                for person in line.people {
                    dot(person, center: CGPoint(x: x + 8, y: y + 5 + 8), size: 15)
                    x += 17
                }
                drawRight(Money.editString(line.cents), font: .monospacedDigitSystemFont(ofSize: 11, weight: .semibold), color: ink, right: right, y: y + 6)
                y += rowHeight
                dashed(y: y, from: left, to: right)
            }

            ensure(70)
            y += 10
            amountRow(String(localized: "Food and drinks"), Money.editString(data.itemsCents), muted, .systemFont(ofSize: 11))
            if data.tipCents > 0 {
                amountRow(String(localized: "Tip, split in proportion"), Money.editString(data.tipCents), muted, .systemFont(ofSize: 11))
            }
            y += 4
            amountRow(String(localized: "Total"), Money.plain(data.totalCents), ink, .systemFont(ofSize: 14, weight: .heavy))
            y += 20

            // Wie is welk puntje, met betaallinks
            let rows = data.people.map { $0.link.isEmpty || $0.isPaid ? 26.0 : 42.0 }
            let boxHeight = 34 + rows.reduce(0, +)
            ensure(boxHeight)
            let box = CGRect(x: left, y: y, width: width, height: boxHeight)
            mint.setFill()
            UIBezierPath(roundedRect: box, cornerRadius: 10).fill()
            var by = y + 12
            draw(String(localized: "Who is which dot"), font: .systemFont(ofSize: 10, weight: .semibold),
                 color: UIColor(red: 11 / 255, green: 94 / 255, blue: 71 / 255, alpha: 1), at: CGPoint(x: left + 14, y: by))
            by += 20
            for person in data.people {
                dot(person, center: CGPoint(x: left + 14 + 9, y: by + 9), size: 18)
                draw(person.name, font: .systemFont(ofSize: 12, weight: .semibold), color: ink, at: CGPoint(x: left + 42, y: by + 2))
                var amount = Money.plain(person.cents)
                if person.isPaid && !person.isMe { amount = String(localized: "\(amount) (paid)") }
                drawRight(amount, font: .monospacedDigitSystemFont(ofSize: 12, weight: .heavy), color: ink, right: right - 14, y: by + 2)
                by += 24
                if !person.link.isEmpty && !person.isPaid {
                    let font = UIFont.systemFont(ofSize: 10)
                    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: green, .underlineStyle: NSUnderlineStyle.single.rawValue]
                    let text = NSAttributedString(string: person.link, attributes: attrs)
                    let size = text.boundingRect(with: CGSize(width: width - 56, height: 14), options: [.usesLineFragmentOrigin], context: nil).size
                    let rect = CGRect(x: left + 42, y: by - 4, width: min(size.width, width - 56), height: 14)
                    text.draw(with: rect, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil)
                    if let url = URL(string: person.link) { UIGraphicsSetPDFContextURLForRect(url, rect) }
                    by += 16
                }
            }
            y += boxHeight + 16

            // Voetregel
            ensure(30)
            drawWrapped(String(localized: "Shared lines are split equally, the tip in proportion to what everyone had. Made with Splitr, splitr.lrvdlinden.app"),
                        font: .systemFont(ofSize: 9), color: muted, rect: CGRect(x: left, y: y, width: width, height: 30))

        }
    }

    private static func draw(_ text: String, font: UIFont, color: UIColor, at point: CGPoint) {
        NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color]).draw(at: point)
    }

    private static func drawRight(_ text: String, font: UIFont, color: UIColor, right: CGFloat, y: CGFloat) {
        let s = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        s.draw(at: CGPoint(x: right - s.size().width, y: y))
    }

    private static func drawWrapped(_ text: String, font: UIFont, color: UIColor, rect: CGRect) {
        NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
            .draw(with: rect, options: [.usesLineFragmentOrigin], context: nil)
    }

    private static func height(of text: String, font: UIFont, width: CGFloat) -> CGFloat {
        ceil(NSAttributedString(string: text, attributes: [.font: font])
            .boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin], context: nil).height)
    }
}
