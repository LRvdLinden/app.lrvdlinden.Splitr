import SwiftData
import SwiftUI
import WidgetKit

@main
struct SplitrApp: App {
    @AppStorage(SettingsKey.appearance) private var appearance: AppearanceSetting = .system
    @State private var model = AppModel()
    @State private var lock = AppLock()
    private let container = SplitrStore.makeContainer(.app)

    init() {
        if UserDefaults.standard.bool(forKey: SettingsKey.faceID) {
            _lock = State(initialValue: { let l = AppLock(); l.isLocked = true; return l }())
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(lock)
                .preferredColorScheme(appearance.colorScheme)
                .tint(Theme.accent)
        }
        .modelContainer(container)
    }
}

/// Staat die door de hele app gedeeld wordt.
@MainActor
@Observable
final class AppModel {
    /// Bestand (PDF/foto) dat geïmporteerd moet worden (via "Open in" of de delen-extensie).
    var pendingImport: URL?
    /// Open de flow voor een nieuwe bon.
    var showNewBill = false
    /// Rekening die vanuit een melding of widget geopend moet worden.
    var openBillID: UUID?

    func checkInbox() {
        guard pendingImport == nil, let first = ReceiptInbox.pending().first else { return }
        pendingImport = first
        showNewBill = true
    }

    func handle(url: URL) {
        if url.isFileURL {
            pendingImport = url
            showNewBill = true
            return
        }
        guard url.scheme == "splitr" else { return }
        switch url.host() {
        case "new": showNewBill = true
        case "bill":
            if let id = UUID(uuidString: url.lastPathComponent) { openBillID = id }
        default: break
        }
    }

    static func refreshWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(AppLock.self) private var lock
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var context
    @AppStorage(SettingsKey.onboardingDone) private var onboardingDone = false
    @State private var showSplash = true

    var body: some View {
        ZStack {
            HomeView()
                .fullScreenCover(isPresented: Binding(
                    get: { !onboardingDone && !showSplash },
                    set: { if !$0 { onboardingDone = true } })) {
                    OnboardingView()
                }

            if lock.isLocked && !showSplash {
                LockView(lock: lock)
                    .transition(.opacity)
                    .zIndex(1)
            }
            if showSplash {
                SplashView()
                    .transition(.opacity)
                    .zIndex(2)
            }
        }
        .animation(.easeOut(duration: 0.25), value: lock.isLocked)
        .reviewPrompt(isCalm: !showSplash && onboardingDone && !lock.isLocked && !model.showNewBill)
        .task {
            // Welkom alleen bij het allereerste gebruik: wie al bonnen heeft
            // (bijv. na herinstallatie via iCloud) slaat het over.
            if !onboardingDone, ((try? context.fetchCount(FetchDescriptor<Bill>())) ?? 0) > 0 {
                onboardingDone = true
            }
            try? await Task.sleep(for: .milliseconds(900))
            withAnimation(.easeOut(duration: 0.3)) { showSplash = false }
            model.checkInbox()
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background: lock.lockIfNeeded()
            case .active:
                if lock.isLocked && !showSplash { lock.unlock() }
                model.checkInbox()
            default: break
            }
        }
        .onOpenURL { model.handle(url: $0) }
    }
}

struct SplashView: View {
    @State private var appear = false

    var body: some View {
        ZStack {
            Color("LaunchBackground").ignoresSafeArea()
            VStack(spacing: 18) {
                Image("LaunchLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 120)
                    .scaleEffect(appear ? 1 : 0.92)
                Text(verbatim: "Splitr")
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.deep)
                    .opacity(appear ? 1 : 0)
                    .offset(y: appear ? 0 : 8)
                Text("Fair splitting, no hassle")
                    .font(.headline)
                    .foregroundStyle(Theme.deep.opacity(0.85))
                    .opacity(appear ? 1 : 0)
            }
        }
        .accessibilityElement(children: .combine)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { appear = true }
        }
    }
}
