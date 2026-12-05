import MessageUI
import SwiftUI
import UIKit

/// Wat er gedeeld wordt: bestanden plus tekst.
struct SharePayload: Identifiable {
    let id = UUID()
    let items: [Any]
}

/// Het deelmenu van iOS (WhatsApp, Berichten, AirDrop …).
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// Mail met onderwerp, tekst en bijlage. Splitr verstuurt zelf niets.
struct MailDraft: Identifiable {
    let id = UUID()
    let subject: String
    let body: String
    let attachment: Data
    let fileName: String
}

struct MailComposeView: UIViewControllerRepresentable {
    let draft: MailDraft
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(dismiss: { dismiss() }) }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let vc = MFMailComposeViewController()
        vc.mailComposeDelegate = context.coordinator
        vc.setSubject(draft.subject)
        vc.setMessageBody(draft.body, isHTML: false)
        vc.addAttachmentData(draft.attachment, mimeType: "application/pdf", fileName: draft.fileName)
        return vc
    }

    func updateUIViewController(_ controller: MFMailComposeViewController, context: Context) {}

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let dismiss: () -> Void
        init(dismiss: @escaping () -> Void) { self.dismiss = dismiss }

        func mailComposeController(_ controller: MFMailComposeViewController,
                                   didFinishWith result: MFMailComposeResult, error: Error?) {
            dismiss()
        }
    }
}

/// Maakt de bestanden voor delen, in de tijdelijke map.
enum ReceiptFiles {
    @MainActor
    static func image(for bill: Bill) -> URL? {
        let data = ReceiptShareData(bill: bill)
        guard let png = ReceiptImageCard.png(for: data) else { return nil }
        return write(png, name: data.fileStem + ".png")
    }

    @MainActor
    static func pdf(for bill: Bill) -> (data: Data, name: String) {
        let data = ReceiptShareData(bill: bill)
        return (ReceiptPDF.make(data), data.fileStem + ".pdf")
    }

    static func write(_ data: Data, name: String) -> URL? {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("Share", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}
