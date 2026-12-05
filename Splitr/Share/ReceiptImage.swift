import SwiftUI
import UIKit

/// De bon als afbeelding voor WhatsApp: groen kader, elke regel met de
/// puntjes van wie het had en onderaan wie welk puntje is.
/// Getekend op 360 pt breed en weergegeven op 3×, dus 1080 px.
struct ReceiptImageCard: View {
    let data: ReceiptShareData

    private let green = Color(red: 15 / 255, green: 122 / 255, blue: 92 / 255)
    private let mint = Color(red: 217 / 255, green: 247 / 255, blue: 230 / 255)
    private let ink = Color(red: 22 / 255, green: 24 / 255, blue: 27 / 255)
    private let muted = Color(red: 85 / 255, green: 90 / 255, blue: 97 / 255)
    private let deep = Color(red: 11 / 255, green: 94 / 255, blue: 71 / 255)

    var body: some View {
        VStack(spacing: 11) {
            HStack(spacing: 6) {
                if let icon = AppInfoFooter.appIcon {
                    icon.resizable().frame(width: 22, height: 22)
                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                }
                Text(verbatim: "Splitr").font(.system(size: 14, weight: .heavy))
                Spacer()
                Text(verbatim: data.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year()))
                    .font(.system(size: 9))
                    .opacity(0.9)
            }
            .foregroundStyle(.white)

            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: data.title)
                    .font(.system(size: 16, weight: .heavy))
                    .padding(.bottom, 6)
                ForEach(data.lines) { line in
                    HStack(spacing: 5) {
                        Text(verbatim: line.name)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        HStack(spacing: 2) {
                            ForEach(line.people) { Dot(person: $0, size: 12) }
                        }
                        Text(verbatim: Money.editString(line.cents))
                            .fontWeight(.semibold)
                            .monospacedDigit()
                            .frame(minWidth: 40, alignment: .trailing)
                    }
                    .font(.system(size: 10))
                    .padding(.vertical, 4.5)
                    .overlay(alignment: .bottom) { DashedLine().stroke(Color.black.opacity(0.15), style: StrokeStyle(lineWidth: 0.5, dash: [2, 2])).frame(height: 0.5) }
                }
                if data.tipCents > 0 {
                    HStack {
                        Text("Tip, split in proportion")
                        Spacer()
                        Text(verbatim: Money.editString(data.tipCents)).fontWeight(.semibold).monospacedDigit()
                    }
                    .font(.system(size: 10))
                    .foregroundStyle(muted)
                    .padding(.top, 6)
                }
                HStack {
                    Text("Total")
                    Spacer()
                    Text(verbatim: Money.plain(data.totalCents)).monospacedDigit()
                }
                .font(.system(size: 12, weight: .heavy))
                .padding(.top, 4)
            }
            .foregroundStyle(ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(.white, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 0) {
                Text("Who is which dot")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(deep)
                    .padding(.bottom, 2)
                ForEach(data.people) { person in
                    HStack(spacing: 5) {
                        Dot(person: person, size: 14)
                        Text(verbatim: person.name).fontWeight(.semibold)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if person.isPaid && !person.isMe {
                            Text("paid").foregroundStyle(muted)
                        }
                        Text(verbatim: Money.plain(person.cents)).fontWeight(.heavy).monospacedDigit()
                    }
                    .font(.system(size: 10))
                    .foregroundStyle(ink)
                    .padding(.vertical, 4)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(mint, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            Text("Split with Splitr")
                .font(.system(size: 7.5))
                .foregroundStyle(.white.opacity(0.85))
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 21)
        .frame(width: 360)
        .frame(minHeight: 450, alignment: .top)
        .background(green)
        .environment(\.colorScheme, .light)
    }

    /// PNG van 1080 px breed (minstens 1350 hoog).
    @MainActor
    static func png(for data: ReceiptShareData) -> Data? {
        let renderer = ImageRenderer(content: ReceiptImageCard(data: data))
        renderer.scale = 3
        renderer.isOpaque = true
        return renderer.uiImage?.pngData()
    }
}

/// Gekleurd puntje met letter, zodat het ook zonder kleur te lezen is.
struct Dot: View {
    let person: ReceiptShareData.Person
    let size: CGFloat

    var body: some View {
        Text(verbatim: person.label)
            .font(.system(size: size * (person.label.count > 1 ? 0.42 : 0.52), weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(person.color, in: Circle())
    }
}

private struct DashedLine: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return p
    }
}
