import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// "Deel → Splitr": een PDF of foto van een bon (bijv. uit Mail of Safari)
/// gaat naar de inbox van Splitr; bij het openen van Splitr start het verdelen.
final class ShareViewController: UIViewController {
    private var state = ShareState()

    override func viewDidLoad() {
        super.viewDidLoad()
        let host = UIHostingController(rootView: ShareSheetView(state: state) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        })
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
        Task { await receive() }
    }

    private func receive() async {
        let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? [])
            .flatMap { $0.attachments ?? [] }
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.pdf.identifier),
               let data = await load(provider, type: .pdf) {
                save(data, ext: "pdf")
                return
            }
            if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier),
               let data = await load(provider, type: .image) {
                save(data, ext: "jpg")
                return
            }
        }
        await MainActor.run { state.phase = .failed }
    }

    private func load(_ provider: NSItemProvider, type: UTType) async -> Data? {
        await withCheckedContinuation { continuation in
            provider.loadDataRepresentation(forTypeIdentifier: type.identifier) { data, _ in
                if type == .image, let data, let image = UIImage(data: data) {
                    continuation.resume(returning: image.jpegData(compressionQuality: 0.85))
                } else {
                    continuation.resume(returning: data)
                }
            }
        }
    }

    private func save(_ data: Data, ext: String) {
        let ok = (try? ReceiptInbox.store(data: data, fileExtension: ext)) != nil
        Task { @MainActor in state.phase = ok ? .saved : .failed }
    }
}

@MainActor
@Observable
final class ShareState {
    enum Phase { case working, saved, failed }
    var phase: Phase = .working
}

struct ShareSheetView: View {
    let state: ShareState
    let close: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            switch state.phase {
            case .working:
                ProgressView().controlSize(.large)
            case .saved:
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(SplitrColors.green)
                Text("Receipt sent to Splitr")
                    .font(.title3.weight(.bold))
                Text("Open Splitr to split it with your group.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            case .failed:
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(SplitrColors.warning)
                Text("This file could not be added")
                    .font(.title3.weight(.bold))
                Text("Share a PDF or a photo of a receipt.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: close) {
                Text("Done")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(SplitrColors.green)
            .controlSize(.large)
            .disabled(state.phase == .working)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}
