import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers
import VisionKit

/// Stappen van het verdelen.
enum BillStep: Hashable {
    case review, people, assign, share
}

/// Sheet voor een nieuwe bon: bron kiezen → regels → personen → verdelen → delen.
struct NewBillFlow: View {
    let onFinish: (Bill) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var bill: Bill?
    @State private var path: [BillStep] = []

    var body: some View {
        NavigationStack(path: $path) {
            AddReceiptView { created in
                bill = created
                path.append(.review)
            }
            .navigationDestination(for: BillStep.self) { step in
                if let bill {
                    switch step {
                    case .review: ReviewItemsView(bill: bill) { path.append(.people) }
                    case .people: PeopleView(bill: bill) { path.append(.assign) }
                    case .assign: AssignView(bill: bill) { path.append(.share) }
                    case .share:
                        ShareBillView(bill: bill, isNew: true) {
                            bill.isFinished = true
                            try? context.save()
                            Reminders.schedule(for: bill)
                            AppModel.refreshWidgets()
                            dismiss()
                            onFinish(bill)
                        }
                    }
                }
            }
        }
    }
}

/// Eerste stap: waar komt de bon vandaan?
struct AddReceiptView: View {
    let onCreated: (Bill) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(AppModel.self) private var model
    @AppStorage(SettingsKey.myName) private var myName = ""
    @AppStorage(SettingsKey.payLink) private var defaultPayLink = ""
    @AppStorage(SettingsKey.defaultTip) private var defaultTip = 0
    @AppStorage(SettingsKey.reminderDays) private var reminderDays = 3

    @State private var showScanner = false
    @State private var showFiles = false
    @State private var photoItem: PhotosPickerItem?
    @State private var isReading = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: "doc.text.viewfinder")
                    .font(.system(size: 52, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .padding(.top, 24)
                    .accessibilityHidden(true)
                Text("Add a receipt")
                    .font(.title2.weight(.bold))
                Text("Scan the paper receipt, or choose a photo or PDF of an online receipt.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)

                VStack(spacing: 10) {
                    if VNDocumentCameraViewController.isSupported {
                        sourceButton("Scan receipt", "camera.viewfinder", prominent: true) { showScanner = true }
                    }
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        sourceLabel("From Photos", "photo.on.rectangle")
                    }
                    .buttonStyle(.bordered)
                    sourceButton("File or PDF", "doc.richtext") { showFiles = true }
                    sourceButton("Enter manually", "square.and.pencil") { create(from: ParsedReceipt(), image: nil) }
                }
                .controlSize(.large)
                .padding(.top, 8)

                Label("The receipt is only read on your phone.", systemImage: "lock.fill")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 6)
            }
            .padding(20)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("New receipt")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
        .overlay {
            if isReading {
                ZStack {
                    Color.black.opacity(0.25).ignoresSafeArea()
                    VStack(spacing: 12) {
                        ProgressView().controlSize(.large)
                        Text("Reading receipt…").font(.headline)
                    }
                    .padding(28)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
            }
        }
        .fullScreenCover(isPresented: $showScanner) {
            DocumentScanner { images in
                showScanner = false
                guard !images.isEmpty else { return }
                read {
                    let parsed = try await ReceiptReader.read(images: images)
                    return (parsed, images.first)
                }
            }
            .ignoresSafeArea()
        }
        .fileImporter(isPresented: $showFiles, allowedContentTypes: [.pdf, .image]) { result in
            if case .success(let url) = result {
                read { try await ReceiptReader.read(fileAt: url) }
            }
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            photoItem = nil
            read {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else { throw ReceiptReaderError.unreadable }
                let parsed = try await ReceiptReader.read(images: [image])
                return (parsed, image)
            }
        }
        .alert("Could not read the receipt", isPresented: Binding(
            get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("Enter manually") { create(from: ParsedReceipt(), image: nil) }
            Button("OK", role: .cancel) {}
        } message: {
            Text(verbatim: errorMessage ?? "")
        }
        .task {
            // Bon via "Open in Splitr" of de delen-extensie.
            if let url = model.pendingImport {
                model.pendingImport = nil
                read {
                    let result = try await ReceiptReader.read(fileAt: url)
                    ReceiptInbox.remove(url)
                    return result
                }
            }
        }
    }

    private func sourceLabel(_ title: LocalizedStringKey, _ symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
    }

    @ViewBuilder
    private func sourceButton(_ title: LocalizedStringKey, _ symbol: String, prominent: Bool = false,
                              action: @escaping () -> Void) -> some View {
        if prominent {
            Button(action: action) { sourceLabel(title, symbol) }.buttonStyle(.borderedProminent)
        } else {
            Button(action: action) { sourceLabel(title, symbol) }.buttonStyle(.bordered)
        }
    }

    private func read(_ work: @escaping () async throws -> (ParsedReceipt, UIImage?)) {
        isReading = true
        Task {
            do {
                let (parsed, image) = try await work()
                isReading = false
                create(from: parsed, image: image)
            } catch {
                isReading = false
                errorMessage = (error as? LocalizedError)?.errorDescription
                    ?? ReceiptReaderError.unreadable.errorDescription
            }
        }
    }

    private func create(from parsed: ParsedReceipt, image: UIImage?) {
        let bill = Bill(title: parsed.merchant ?? "", date: parsed.date ?? .now)
        bill.receiptTotalCents = parsed.totalCents ?? 0
        bill.receiptImage = image?.storageJPEG()
        bill.payLink = defaultPayLink
        bill.reminderDays = reminderDays
        if defaultTip > 0 {
            bill.tipMode = .percent
            bill.tipPercent = Double(defaultTip)
        }
        context.insert(bill)
        for (index, line) in parsed.lines.enumerated() {
            let item = BillItem(name: line.name, priceCents: line.priceCents, quantity: line.quantity, sortOrder: index)
            context.insert(item)
            item.bill = bill
        }
        let name = myName.trimmingCharacters(in: .whitespaces)
        let me = Participant(name: name.isEmpty ? String(localized: "Me") : name, colorIndex: 0, isMe: true)
        context.insert(me)
        me.bill = bill
        try? context.save()
        onCreated(bill)
    }
}

/// VisionKit-documentscanner: rechtzetten en bijsnijden gaat automatisch.
struct DocumentScanner: UIViewControllerRepresentable {
    let onFinish: ([UIImage]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: VNDocumentCameraViewController, context: Context) {}

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let onFinish: ([UIImage]) -> Void
        init(onFinish: @escaping ([UIImage]) -> Void) { self.onFinish = onFinish }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFinishWith scan: VNDocumentCameraScan) {
            onFinish((0..<scan.pageCount).map { scan.imageOfPage(at: $0) })
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            onFinish([])
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            onFinish([])
        }
    }
}

extension UIImage {
    /// Verkleind JPEG-bestand om bij de bon te bewaren (gaat mee in iCloud).
    func storageJPEG(maxSide: CGFloat = 1600) -> Data? {
        let longest = max(size.width, size.height)
        let scale = longest > maxSide ? maxSide / longest : 1
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: 0.6)
    }
}
