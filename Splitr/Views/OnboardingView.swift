import SwiftUI

/// Drie welkomstschermen bij de eerste start.
struct OnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.onboardingDone) private var onboardingDone = false
    @AppStorage(SettingsKey.myName) private var myName = ""
    @State private var page = 0
    @FocusState private var nameFocused: Bool

    private struct Page {
        let symbol: String
        let title: LocalizedStringKey
        let text: LocalizedStringKey
    }

    private let pages: [Page] = [
        Page(symbol: "doc.text.viewfinder", title: "Scan or upload your receipt",
             text: "Take a photo of the receipt, pick one from Photos or open a PDF. Splitr reads every line on your phone itself."),
        Page(symbol: "person.3.fill", title: "Tap who had what",
             text: "Shared dishes are split equally, and the tip is shared fairly according to what everyone ordered."),
        Page(symbol: "paperplane.fill", title: "Share and get paid",
             text: "Send a ready-made message to the group with your Tikkie or payment link, and tick off who has paid."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { i in
                    pageView(pages[i], isLast: i == pages.count - 1)
                        .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button {
                if page < pages.count - 1 {
                    withAnimation { page += 1 }
                } else {
                    onboardingDone = true
                    dismiss()
                }
            } label: {
                (page < pages.count - 1 ? Text("Next") : Text("Get started"))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
            .sensoryFeedback(.selection, trigger: page)
        }
        .background(Theme.mint.ignoresSafeArea())
        .interactiveDismissDisabled()
    }

    private func pageView(_ p: Page, isLast: Bool) -> some View {
        ScrollView {
            VStack(spacing: 22) {
                Spacer(minLength: 60)
                Image(systemName: p.symbol)
                    .font(.system(size: 64, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 128, height: 128)
                    .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 32, style: .continuous))
                    .accessibilityHidden(true)
                Text(p.title)
                    .font(.title.weight(.bold))
                    .multilineTextAlignment(.center)
                Text(p.text)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                if isLast {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Your name")
                            .font(.subheadline.weight(.semibold))
                        TextField("For example Sam", text: $myName)
                            .textContentType(.givenName)
                            .focused($nameFocused)
                            .padding(12)
                            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        Text("Used in the message to your group. You can change it later in Settings.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 8)
                }
                Spacer(minLength: 60)
            }
            .padding(.horizontal, 28)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
    }
}
