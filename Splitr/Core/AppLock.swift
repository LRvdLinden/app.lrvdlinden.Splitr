import LocalAuthentication
import SwiftUI

/// Optionele vergrendeling met Face ID / Touch ID / toegangscode.
@MainActor
@Observable
final class AppLock {
    var isLocked = false
    private var isAuthenticating = false

    var isEnabled: Bool { UserDefaults.standard.bool(forKey: SettingsKey.faceID) }

    /// Naam van de beschikbare biometrie voor in instellingen.
    static var biometryName: LocalizedStringKey {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return "Lock with Face ID"
        case .touchID: return "Lock with Touch ID"
        case .opticID: return "Lock with Optic ID"
        default: return "Lock with passcode"
        }
    }

    static var canAuthenticate: Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
    }

    func lockIfNeeded() {
        if isEnabled { isLocked = true }
    }

    func unlock() {
        guard isLocked, !isAuthenticating else { return }
        isAuthenticating = true
        let context = LAContext()
        context.localizedCancelTitle = String(localized: "Cancel")
        context.evaluatePolicy(.deviceOwnerAuthentication,
                               localizedReason: String(localized: "Unlock Splitr")) { success, _ in
            Task { @MainActor in
                self.isAuthenticating = false
                if success { self.isLocked = false }
            }
        }
    }

    /// Vraag bij het aanzetten meteen één keer om bevestiging.
    static func confirmEnable() async -> Bool {
        let context = LAContext()
        return (try? await context.evaluatePolicy(.deviceOwnerAuthentication,
                                                   localizedReason: String(localized: "Unlock Splitr"))) ?? false
    }
}

struct LockView: View {
    let lock: AppLock

    var body: some View {
        ZStack {
            Color("LaunchBackground").ignoresSafeArea()
            VStack(spacing: 24) {
                Image("LaunchLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 96)
                    .accessibilityHidden(true)
                Text("Splitr is locked")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.deep)
                Button {
                    lock.unlock()
                } label: {
                    Label("Unlock", systemImage: "faceid")
                        .font(.headline)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .onAppear { lock.unlock() }
    }
}
