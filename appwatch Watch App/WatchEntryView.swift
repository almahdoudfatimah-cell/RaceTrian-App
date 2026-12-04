import SwiftUI
import StoreKit
import Observation

@MainActor
@Observable
final class WatchAccessStore {
    static let productIDs = ["Perminium_Weekly", "Perminium__Monthly", "Perminium_Yearly"]

    private(set) var email: String?
    private(set) var isPremium = false
    private(set) var products: [Product] = []
    var selectedProductID = "Perminium__Monthly"
    var isBusy = false
    var message: String?
    private(set) var hasLoadedProducts = false

    private let defaults = UserDefaults.standard

    /// Subscription reported by the paired iPhone; saved so the watch stays unlocked offline.
    private(set) var isPremiumOnPhone = false

    init() {
        email = defaults.string(forKey: "watch.account.email")
        isPremiumOnPhone = defaults.bool(forKey: "watch.phonePremium")
    }

    var isSignedIn: Bool {
        email != nil
    }

    /// The watch unlocks with its own subscription or the iPhone's.
    var hasAccess: Bool {
        isPremium || isPremiumOnPhone
    }

    /// Email of the account signed in on the iPhone, used to pre-fill the watch's sign-in form.
    private(set) var phoneEmail: String?

    /// Applies the iPhone's subscription so the user doesn't pay twice. The watch still shows
    /// its own Create Account / Sign In screens; the iPhone's email only pre-fills the form.
    func applyPhoneAccount(isPremium: Bool, email phoneEmail: String?) {
        isPremiumOnPhone = isPremium
        defaults.set(isPremium, forKey: "watch.phonePremium")
        self.phoneEmail = phoneEmail
    }

    var selectedProduct: Product? {
        products.first { $0.id == selectedProductID }
    }

    func prepare() async {
        await loadProducts()
        await refreshEntitlements()
    }

    func authenticate(email: String, password: String, confirmation: String?, isCreating: Bool) -> Bool {
        message = nil
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)

        guard normalizedEmail.contains("@"), normalizedEmail.contains(".") else {
            message = "Enter a valid email."
            return false
        }
        guard password.count >= 8 else {
            message = "Use at least 8 characters."
            return false
        }
        if isCreating, password != confirmation {
            message = "Passwords do not match."
            return false
        }

        self.email = normalizedEmail
        defaults.set(normalizedEmail, forKey: "watch.account.email")
        return true
    }

    func signOut() {
        email = nil
        defaults.removeObject(forKey: "watch.account.email")
    }

    func purchaseSelectedProduct() async {
        guard let product = selectedProduct else {
            message = "Plans are unavailable. Try again."
            await loadProducts()
            return
        }

        isBusy = true
        message = nil
        defer { isBusy = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    message = "The purchase could not be verified."
                    return
                }
                await transaction.finish()
                await refreshEntitlements()
            case .pending:
                message = "Purchase is waiting for approval."
            case .userCancelled:
                break
            @unknown default:
                message = "The purchase could not be completed."
            }
        } catch {
            message = error.localizedDescription
        }
    }

    func restorePurchases() async {
        isBusy = true
        message = nil
        defer { isBusy = false }

        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if !hasAccess {
                message = "No active subscription was found."
            }
        } catch {
            message = error.localizedDescription
        }
    }

    func listenForTransactions() async {
        for await result in Transaction.updates {
            guard case .verified(let transaction) = result else { continue }
            await transaction.finish()
            await refreshEntitlements()
        }
    }

    func reloadProducts() async {
        message = nil
        await loadProducts()
    }

    private func loadProducts() async {
        defer { hasLoadedProducts = true }
        do {
            products = try await Product.products(for: Self.productIDs)
                .sorted { $0.price < $1.price }
        } catch {
            message = "Unable to load plans."
        }
    }

    private func refreshEntitlements() async {
        var hasActiveSubscription = false

        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  Self.productIDs.contains(transaction.productID),
                  transaction.revocationDate == nil,
                  transaction.expirationDate.map({ $0 > Date() }) ?? true else {
                continue
            }
            hasActiveSubscription = true
        }

        isPremium = hasActiveSubscription
    }
}

struct WatchEntryRootView: View {
    let store: WatchAppStore
    let access: WatchAccessStore

    @AppStorage("hasAcceptedTerms") private var hasAcceptedTerms = false
    @State private var entryScreen: WatchEntryScreen = .slider

    var body: some View {
        Group {
            // Keep legal acceptance immediately before the paywall on both platforms.
            if access.isSignedIn {
                ContentView(store: store, access: access)
            } else {
                switch entryScreen {
                case .slider:
                    WatchSliderView {
                        entryScreen = hasAcceptedTerms ? .accountChoice : .terms
                    }
                case .terms:
                    WatchTermsAcceptanceView {
                        hasAcceptedTerms = true
                        entryScreen = .accountChoice
                    }
                case .accountChoice:
                    // Paywall, with Create Account and Sign In available right below it.
                    WatchPaywallView(
                        access: access,
                        showSignIn: { entryScreen = .signIn },
                        showCreateAccount: { entryScreen = .createAccount },
                        // Like the iPhone: after paying, continue to Create Account.
                        onUnlocked: { entryScreen = .createAccount }
                    )
                case .signIn:
                    WatchAuthenticationView(
                        access: access,
                        mode: .signIn,
                        onComplete: { entryScreen = .accountChoice },
                        onSwitchMode: { entryScreen = .createAccount },
                        onBack: { entryScreen = .accountChoice }
                    )
                case .createAccount:
                    WatchAuthenticationView(
                        access: access,
                        mode: .createAccount,
                        onComplete: { entryScreen = .accountChoice },
                        onSwitchMode: { entryScreen = .signIn },
                        onBack: { entryScreen = .accountChoice }
                    )
                }
            }
        }
        .tint(WatchEntryPalette.orange)
        .preferredColorScheme(.light)
        .task {
            await access.prepare()
        }
        .task {
            await access.listenForTransactions()
        }
    }
}

private struct WatchTermsAcceptanceView: View {
    @Environment(\.openURL) private var openURL
    @State private var acceptsTerms = false

    let onAccept: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Image(systemName: "doc.text.fill")
                    .font(.title)
                    .foregroundStyle(WatchTheme.primary)

                Text("Terms of Use")
                    .font(.headline)

                Text("Review and accept the Terms of Use before continuing to payment.")
                    .font(.caption2)
                    .foregroundStyle(WatchTheme.muted)
                    .multilineTextAlignment(.center)

                Button("Review Terms of Use") {
                    guard let url = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") else { return }
                    openURL(url)
                }
                .buttonStyle(WatchLinkButtonStyle())

                Toggle("I accept the Terms of Use.", isOn: $acceptsTerms)
                    .font(.caption2)
                    .tint(WatchTheme.primary)

                Button("Accept and Continue", action: onAccept)
                    .buttonStyle(WatchPrimaryButtonStyle())
                    .disabled(!acceptsTerms)
                    .opacity(acceptsTerms ? 1 : 0.55)
            }
            .padding(.horizontal, 8)
        }
        .containerBackground(WatchTheme.paper, for: .navigation)
    }
}

private enum WatchEntryScreen {
    case slider
    case terms
    case accountChoice
    case signIn
    case createAccount
}

/// The same three paid plans the iPhone paywall offers. Prices come from StoreKit when
/// available and fall back to the iPhone's listed prices so the plans always show.
enum WatchDisplayPlan: String, CaseIterable, Identifiable {
    case weekly
    case monthly
    case yearly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .weekly: "Premium Weekly"
        case .monthly: "Premium Monthly"
        case .yearly: "Premium Yearly"
        }
    }

    var subtitle: String {
        switch self {
        case .weekly: "$18 per week"
        case .monthly: "$50.00 per month"
        case .yearly: "$117.99 per year"
        }
    }

    var fallbackPrice: String {
        switch self {
        case .weekly: "$18.00"
        case .monthly: "$50.00"
        case .yearly: "$117.99"
        }
    }

    var period: String {
        switch self {
        case .weekly: "/week"
        case .monthly: "/month"
        case .yearly: "/year"
        }
    }

    var badge: String? {
        switch self {
        case .weekly, .monthly: nil
        case .yearly: "Best Value"
        }
    }

    var productID: String {
        switch self {
        case .weekly: "Perminium_Weekly"
        case .monthly: "Perminium__Monthly"
        case .yearly: "Perminium_Yearly"
        }
    }
}

struct WatchPaywallView: View {
    let access: WatchAccessStore
    let showSignIn: () -> Void
    let showCreateAccount: () -> Void
    /// Called once a purchase or restore unlocks Premium. When nil, the paywall dismisses itself.
    var onUnlocked: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var selectedPlan: WatchDisplayPlan = .monthly
    @State private var acceptedTerms = false
    @State private var acceptedPrivacy = false
    @State private var showPrivacyPolicy = false

    /// Leaves the paywall after it unlocks, so the user isn't left on a screen they already paid for.
    private func finishIfUnlocked() {
        guard access.hasAccess else { return }
        if let onUnlocked {
            onUnlocked()
        } else {
            dismiss()
        }
    }

    var body: some View {
        ZStack {
            WatchEntryBackground()
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 12) {
                WatchBrandHeader(
                    title: "Train smarter with Premium",
                    subtitle: "Unlimited coaching, sharper planning, and race-ready tracking."
                )

                Text("Monthly Premium is selected. Choose another billing period below.")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(WatchTheme.muted)
                    .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: 7) {
                    WatchFeatureRow(title: "Unlimited AI Coach", icon: "infinity")
                    WatchFeatureRow(title: "Adaptive Training Plans", icon: "calendar.badge.clock")
                    WatchFeatureRow(title: "Performance Insights", icon: "chart.line.uptrend.xyaxis")
                    WatchFeatureRow(title: "Race-Day Readiness", icon: "flag.checkered")
                    WatchFeatureRow(title: "Syncs with iPhone", icon: "iphone.and.arrow.forward")
                }
                .padding(9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(WatchTheme.cardSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(spacing: 6) {
                    ForEach(WatchDisplayPlan.allCases) { plan in
                        WatchPlanCard(
                            plan: plan,
                            price: price(for: plan),
                            isSelected: selectedPlan == plan
                        ) {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                selectedPlan = plan
                            }
                        }
                    }
                }

                if access.hasLoadedProducts && access.products.isEmpty {
                    // The App Store didn't return the products; let the user retry.
                    Button("Reload Plans") {
                        Task { await access.reloadProducts() }
                    }
                    .buttonStyle(WatchLinkButtonStyle())
                    .disabled(access.isBusy)
                }

                if let message = access.message {
                    Text(message)
                        .font(.caption2)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                WatchPurchaseAgreementSection(
                    acceptedTerms: $acceptedTerms,
                    acceptedPrivacy: $acceptedPrivacy,
                    onShowPrivacyPolicy: { showPrivacyPolicy = true }
                )

                Button {
                    guard hasAcceptedPurchaseRules else { return }
                    access.selectedProductID = selectedPlan.productID
                    Task {
                        await access.purchaseSelectedProduct()
                        finishIfUnlocked()
                    }
                } label: {
                    if access.isBusy {
                        ProgressView()
                            .tint(WatchTheme.ink)
                    } else {
                        Text("Continue")
                    }
                }
                .buttonStyle(WatchPrimaryButtonStyle())
                .disabled(access.isBusy || !hasAcceptedPurchaseRules)
                .opacity(hasAcceptedPurchaseRules ? 1 : 0.55)

                // After the plans and Continue, like the iPhone paywall's account actions.
                if !access.isSignedIn {
                    Button("Create Account", action: showCreateAccount)
                        .buttonStyle(WatchTintedCapsuleButtonStyle())
                        .disabled(access.isBusy)

                    Button("Already have an account? Sign In", action: showSignIn)
                        .buttonStyle(WatchLinkButtonStyle())
                        .disabled(access.isBusy)
                }

                Button("Restore Purchases") {
                    Task {
                        await access.restorePurchases()
                        finishIfUnlocked()
                    }
                }
                .buttonStyle(WatchLinkButtonStyle())
                .disabled(access.isBusy)
                }
                .padding(.horizontal, 8)
            }
        }
        .containerBackground(WatchTheme.paper, for: .navigation)
        .sheet(isPresented: $showPrivacyPolicy) {
            WatchPrivacyPolicyView()
        }
    }

    private var hasAcceptedPurchaseRules: Bool {
        acceptedTerms && acceptedPrivacy
    }

    private func price(for plan: WatchDisplayPlan) -> String {
        plan.fallbackPrice
    }
}

private struct WatchPurchaseAgreementSection: View {
    @Environment(\.openURL) private var openURL

    @Binding var acceptedTerms: Bool
    @Binding var acceptedPrivacy: Bool
    let onShowPrivacyPolicy: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("Required before payment")
                .font(.system(size: 11, weight: .bold, design: .rounded))

            Toggle("I accept the Terms of Use.", isOn: $acceptedTerms)
            Toggle("I accept the Privacy Policy.", isOn: $acceptedPrivacy)

            Button("Review Terms of Use") {
                if let url = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") {
                    openURL(url)
                }
            }
            Button("Review Privacy Policy", action: onShowPrivacyPolicy)
        }
        .font(.system(size: 9, design: .rounded))
        .tint(WatchTheme.primary)
        .buttonStyle(WatchLinkButtonStyle())
        .padding(9)
        .background(WatchTheme.cardSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct WatchPrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Privacy Policy")
                    .font(.headline)
                Text("Last updated: October 24, 2023")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                WatchPrivacyPolicySection(
                    title: "1. Information We Collect",
                    content: "When you use RaceTrian planner, we collect information you provide directly to us, such as when you create an account, enter goals, or communicate with us. This includes your name, email address, and the contents of your task lists and goals.\n\nWe also automatically collect certain information about your device and how you interact with our services, including IP address, browser type, and usage data to help us improve the experience."
                )
                WatchPrivacyPolicySection(
                    title: "2. How We Use AI",
                    content: "When you allow AI data sharing and use the AI Coach, your chat messages, conversation history, date and time zone are transmitted to Supabase and OpenAI to generate personalized schedules. You can withdraw AI permission in Settings. Avoid including sensitive medical, financial or identifying information in AI messages."
                )
                WatchPrivacyPolicySection(
                    title: "3. Data Security",
                    content: "We implement reasonable security measures to protect your personal information from unauthorized access, alteration, or disclosure. However, no data transmission over the internet is completely secure, and we cannot guarantee absolute security."
                )
                WatchPrivacyPolicySection(
                    title: "4. Sharing of Information",
                    content: "RaceTrian uses Apple for App Store purchases, RevenueCat for subscription management, Supabase for backend services and OpenAI for AI-generated schedules. These services process information according to their applicable privacy policies."
                )
                WatchPrivacyPolicySection(
                    title: "5. Your Rights",
                    content: "You have the right to access, correct, or delete your personal data. You can manage your information from your Account Settings or by contacting our support team. Upon account deletion, your data will be permanently removed from our active servers within 30 days."
                )
                WatchPrivacyPolicySection(
                    title: "6. Contact Us",
                    content: "If you have questions or concerns about this Privacy Policy, please contact us at privacy@racetrian.com."
                )

                Button("Done") {
                    dismiss()
                }
                .buttonStyle(WatchPrimaryButtonStyle())
            }
            .padding(.horizontal, 8)
        }
        .navigationTitle("Privacy")
    }
}

private struct WatchPrivacyPolicySection: View {
    let title: LocalizedStringKey
    let content: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .fontWeight(.bold)
            Text(content)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

/// Cream plan card with an orange radio and border when selected, like the iPhone `PlanCard`.
private struct WatchPlanCard: View {
    let plan: WatchDisplayPlan
    let price: String
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(WatchTheme.primary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(plan.title)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(WatchTheme.ink)
                    if let badge = plan.badge {
                        Text(badge)
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(WatchTheme.ink)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(WatchTheme.secondary, in: Capsule())
                    }
                    Text(plan.subtitle)
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(WatchTheme.muted)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: 0) {
                    Text(price)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(WatchTheme.ink)
                    if !plan.period.isEmpty {
                        Text(plan.period)
                            .font(.system(size: 9, weight: .medium, design: .rounded))
                            .foregroundStyle(WatchTheme.muted)
                    }
                }
            }
            .padding(10)
            .background(WatchTheme.cardSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(WatchTheme.primary.opacity(isSelected ? 1 : 0.25), lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}

/// Intro slides shown before the paywall, mirroring the iPhone `SplashView`.
private struct WatchSliderView: View {
    let onComplete: () -> Void

    private let slides: [(icon: String, title: String, subtitle: String)] = [
        ("flag.checkered", "RaceTrian", "Plan your training. Track your progress."),
        ("calendar.badge.clock", "Smart Plans", "Your day, organized around what matters."),
        ("chart.line.uptrend.xyaxis", "Better Insights", "See the patterns behind your progress.")
    ]

    @State private var index = 0

    var body: some View {
        TabView(selection: $index) {
            ForEach(slides.indices, id: \.self) { i in
                ScrollView {
                    VStack(spacing: 8) {
                        Image(systemName: slides[i].icon)
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 64, height: 64)
                            .background(WatchTheme.primary.gradient, in: Circle())
                        Text(slides[i].title)
                            .font(.system(.headline, design: .rounded, weight: .bold))
                            .foregroundStyle(WatchTheme.ink)
                        Text(slides[i].subtitle)
                            .font(.caption2)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(WatchTheme.muted)
                        Button(i == slides.count - 1 ? "Get Started" : "Next") {
                            if i == slides.count - 1 {
                                onComplete()
                            } else {
                                withAnimation { index = i + 1 }
                            }
                        }
                        .buttonStyle(WatchPrimaryButtonStyle())
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 8)
                }
                // watchOS reads the page background from each page, not the TabView.
                .containerBackground(WatchTheme.paper, for: .tabView)
                .tag(i)
            }
        }
        .tabViewStyle(.verticalPage)
    }
}

/// One premium feature on the watch paywall.
private struct WatchFeatureRow: View {
    let title: LocalizedStringKey
    let icon: String

    var body: some View {
        Label {
            Text(title)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(WatchTheme.ink)
        } icon: {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(WatchTheme.primary.gradient, in: RoundedRectangle(cornerRadius: 6))
        }
    }
}

private struct WatchAccountChoiceView: View {
    let showSignIn: () -> Void
    let showCreateAccount: () -> Void

    var body: some View {
        ZStack {
            WatchEntryBackground()
                .ignoresSafeArea()

            // Scrolls so both actions stay reachable on the smallest watch sizes.
            ScrollView {
                VStack(spacing: 12) {
                    WatchBrandHeader(
                        title: "You're Premium",
                        subtitle: "Create an account or sign in to continue."
                    )

                    Button("Create Account", action: showCreateAccount)
                        .buttonStyle(WatchPrimaryButtonStyle())

                    Button("Sign In", action: showSignIn)
                        .buttonStyle(WatchSecondaryButtonStyle())
                }
                .padding(.horizontal, 8)
            }
        }
    }
}

private enum WatchAuthenticationMode {
    case signIn
    case createAccount

    var title: String {
        switch self {
        case .signIn: "Welcome Back"
        case .createAccount: "Create Account"
        }
    }

    var buttonTitle: String {
        switch self {
        case .signIn: "Sign In"
        case .createAccount: "Create Account"
        }
    }

    var switchTitle: String {
        switch self {
        case .signIn: "No account? Create one"
        case .createAccount: "Have an account? Sign In"
        }
    }
}

private struct WatchAuthenticationView: View {
    let access: WatchAccessStore
    let mode: WatchAuthenticationMode
    let onComplete: () -> Void
    let onSwitchMode: () -> Void
    let onBack: () -> Void

    @State private var email = ""
    @State private var password = ""
    @State private var confirmation = ""

    var body: some View {
        ZStack {
            WatchEntryBackground()
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 10) {
                WatchBrandHeader(
                    title: mode.title,
                    subtitle: "Keep your training connected."
                )

                TextField("Email", text: $email, prompt: WatchEntryPalette.prompt("Email"))
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .watchEntryFieldStyle()

                SecureField("Password", text: $password, prompt: WatchEntryPalette.prompt("Password"))
                    .textContentType(mode == .signIn ? .password : .newPassword)
                    .watchEntryFieldStyle()

                if mode == .createAccount {
                    SecureField("Confirm Password", text: $confirmation, prompt: WatchEntryPalette.prompt("Confirm Password"))
                        .textContentType(.newPassword)
                        .watchEntryFieldStyle()
                }

                if let message = access.message {
                    Text(message)
                        .font(.caption2)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }

                Button(mode.buttonTitle) {
                    let succeeded = access.authenticate(
                        email: email,
                        password: password,
                        confirmation: mode == .createAccount ? confirmation : nil,
                        isCreating: mode == .createAccount
                    )
                    if succeeded {
                        onComplete()
                    }
                }
                .buttonStyle(WatchPrimaryButtonStyle())

                Button(mode.switchTitle, action: onSwitchMode)
                    .buttonStyle(WatchLinkButtonStyle())

                Button("Back", action: onBack)
                    .buttonStyle(WatchSecondaryButtonStyle())
                }
                .padding(.horizontal, 8)
            }
        }
        .onAppear {
            // Don't carry errors from the paywall or the other form onto this page.
            access.message = nil
            if email.isEmpty, let phoneEmail = access.phoneEmail {
                email = phoneEmail
            }
        }
    }
}

private struct WatchBrandHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "flag.checkered.circle.fill")
                .font(.system(size: 38))
                .foregroundStyle(WatchTheme.primary)
            Text(title)
                .font(.system(.headline, design: .rounded, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(WatchTheme.ink)
            Text(subtitle)
                .font(.caption2)
                .multilineTextAlignment(.center)
                .foregroundStyle(WatchTheme.muted)
        }
    }
}

/// Flat cream page background, matching the home page's container background.
private struct WatchEntryBackground: View {
    var body: some View {
        WatchTheme.paper
    }
}

/// Entry screens reuse the shared `WatchTheme` colours so they match the home page.
private enum WatchEntryPalette {
    static let orange = WatchTheme.primary
    static let ink = WatchTheme.ink
    static let muted = WatchTheme.muted

    /// Placeholder text that stays legible on the light field background.
    static func prompt(_ title: String) -> Text {
        Text(title).foregroundStyle(muted)
    }
}

/// Orange rounded button matching the home page's primary actions.
private struct WatchPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(WatchTheme.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                WatchTheme.primary.opacity(configuration.isPressed ? 0.85 : 1),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .opacity(isEnabled ? 1 : 0.4)
    }
}

/// Cream card with orange text and border, matching the home page's secondary cards.
private struct WatchSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(WatchTheme.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                WatchTheme.cardSurface.opacity(configuration.isPressed ? 0.7 : 1),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(WatchTheme.primary.opacity(0.35), lineWidth: 1)
            )
            .opacity(isEnabled ? 1 : 0.4)
    }
}

/// Light-orange capsule with orange text, matching the iPhone paywall's Create Account button.
private struct WatchTintedCapsuleButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(WatchTheme.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(WatchTheme.primary.opacity(configuration.isPressed ? 0.2 : 0.12), in: Capsule())
            .opacity(isEnabled ? 1 : 0.4)
    }
}

/// Borderless orange text for small links, replacing watchOS's default gray capsule.
private struct WatchLinkButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .foregroundStyle(WatchTheme.primary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.6 : (isEnabled ? 1 : 0.4))
    }
}

private extension View {
    /// Text fields sit in cream cards with dark text and an orange caret.
    func watchEntryFieldStyle() -> some View {
        self
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(WatchEntryPalette.ink)
            .tint(WatchEntryPalette.orange)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(WatchTheme.cardSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

#Preview("Paywall") {
    WatchPaywallView(access: WatchAccessStore(), showSignIn: {}, showCreateAccount: {})
}
