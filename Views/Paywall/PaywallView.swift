import SwiftUI
#if canImport(RevenueCat)
import RevenueCat
#endif
#if canImport(RevenueCatUI)
import RevenueCatUI
#endif
#if canImport(RevenueCat)
typealias AppOfferings = Offerings
#else
typealias AppOfferings = MockOfferings
#endif

struct PaywallView: View {
    var onClose: (() -> Void)?
    var onCreateAccount: (() -> Void)?
    var onSignIn: (() -> Void)?
    var onPurchaseComplete: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @ObservedObject private var premium = PremiumStore.shared
    @ObservedObject private var auth = AuthManager.shared
    @State private var selectedPlanID: String = PremiumPlan.monthly.id
    @State private var acceptedTerms = false
    @State private var acceptedPrivacy = false
    @State private var showPrivacyPolicy = false
    @State private var offerings: AppOfferings?
    @State private var isLoading = false
    @State private var showSuccess = false
    @State private var authenticationErrorMessage: String?

    #if DEBUG
    @State private var showDebug = false
    @State private var debugText: String = ""
    #endif

    @State private var offeringsLoadFailed = false

    /// Local struct to represent display plans including the free trial option
    struct DisplayPlan: Identifiable, Equatable {
        let id: String
        let title: String
        let subtitle: String
        let price: String
        let period: String
        let savingsBadge: String?
        let linkedPremiumPlan: PremiumPlan?
        
        static func == (lhs: DisplayPlan, rhs: DisplayPlan) -> Bool {
            lhs.id == rhs.id &&
            lhs.title == rhs.title &&
            lhs.subtitle == rhs.subtitle &&
            lhs.price == rhs.price &&
            lhs.period == rhs.period &&
            lhs.savingsBadge == rhs.savingsBadge &&
            lhs.linkedPremiumPlan?.rawValue == rhs.linkedPremiumPlan?.rawValue
        }

        static let weekly = DisplayPlan(
            id: PremiumPlan.weekly.id,
            title: "Premium Weekly",
            subtitle: "Flexible weekly access",
            price: "$18.00",
            period: "/week",
            savingsBadge: nil,
            linkedPremiumPlan: .weekly
        )
        static let monthly = DisplayPlan(
            id: PremiumPlan.monthly.id,
            title: "Premium Monthly",
            subtitle: "Flexible monthly access",
            price: "$50.00",
            period: "/month",
            savingsBadge: nil,
            linkedPremiumPlan: .monthly
        )
        static let yearly = DisplayPlan(
            id: PremiumPlan.yearly.id,
            title: "Premium Yearly",
            subtitle: "Annual access",
            price: "$117.99",
            period: "/year",
            savingsBadge: "Best Value",
            linkedPremiumPlan: .yearly
        )
    }

    /// Available plans shown during upgrade.
    private var displayPlans: [DisplayPlan] = [
        .weekly,
        .monthly,
        .yearly
    ]

    init(
        onClose: (() -> Void)? = nil,
        onCreateAccount: (() -> Void)? = nil,
        onSignIn: (() -> Void)? = nil,
        onPurchaseComplete: (() -> Void)? = nil
    ) {
        self.onClose = onClose
        self.onCreateAccount = onCreateAccount
        self.onSignIn = onSignIn
        self.onPurchaseComplete = onPurchaseComplete
    }

    var body: some View {
        ZStack {
            PaperBackground()

            VStack(spacing: 0) {
                topBar

                if isLoading {
                    Spacer()
                    ProgressView().tint(Theme.primary)
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 22) {
                            heroSection
                            Text("Choose a billing period below.")
                                .font(.system(.footnote, design: .rounded))
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 22)
                            valueStrip
                            featuresList
                            plansSection
                            if offeringsLoadFailed {
                                VStack(spacing: 8) {
                                    Text("We couldn’t load purchase options.")
                                        .font(.system(.footnote, design: .rounded))
                                        .foregroundStyle(.secondary)
                                    Button {
                                        Task {
                                            #if canImport(RevenueCat)
                                            do {
                                                offeringsLoadFailed = false
                                                offerings = try await Purchases.shared.offerings()
                                                if offerings?.current == nil && (offerings?.all.isEmpty ?? true) {
                                                    offeringsLoadFailed = true
                                                }
                                            } catch {
                                                offeringsLoadFailed = true
                                            }
                                            #endif
                                        }
                                    } label: {
                                        Label("Try Again", systemImage: "arrow.clockwise")
                                            .font(.system(.caption, design: .rounded, weight: .semibold))
                                    }
                                    .buttonStyle(PressScaleButtonStyle())
                                }
                                .padding(.vertical, 6)
                            }
                            PurchaseAgreementSection(
                                acceptedTerms: $acceptedTerms,
                                acceptedPrivacy: $acceptedPrivacy,
                                onShowPrivacyPolicy: { showPrivacyPolicy = true }
                            )
                            purchaseButton
                            accountActions
                            smallPrint
                        }
                        .padding(.horizontal, Theme.pagePadding(22))
                        .padding(.bottom, 28)
                        .iPadReadableWidth()
                    }
                }
            }
        }
        .overlay {
            if showSuccess { successOverlay }
        }
        .appPageTheme()
        .presentationSizing(.page)
        .interactiveDismissDisabled(premium.isPurchasing)
        .sheet(isPresented: $showPrivacyPolicy) {
            PrivacyPolicyView()
        }
        .alert("Purchase Failed", isPresented: Binding(
            get: { premium.purchaseError != nil },
            set: { if !$0 { premium.purchaseError = nil } }
        )) {
            Button("OK", role: .cancel) { premium.purchaseError = nil }
        } message: {
            Text(premium.purchaseError ?? "")
        }
        .alert("Authentication Required", isPresented: Binding(
            get: { authenticationErrorMessage != nil },
            set: { if !$0 { authenticationErrorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { authenticationErrorMessage = nil }
        } message: {
            Text(authenticationErrorMessage ?? "")
        }
        #if DEBUG
        .sheet(isPresented: $showDebug) {
            NavigationStack {
                ScrollView { Text(debugText).font(.system(.footnote, design: .monospaced)).padding() }
                    .navigationTitle("Paywall Debug")
                    .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Close") { showDebug = false } } }
            }
        }
        #endif
        .task {
            #if canImport(RevenueCat)
            do {
                offeringsLoadFailed = false
                offerings = try await Purchases.shared.offerings()
                if offerings?.current == nil && (offerings?.all.isEmpty ?? true) {
                    offeringsLoadFailed = true
                }
            } catch {
                offeringsLoadFailed = true
            }
            #else
            // Mock delay for testing
            try? await Task.sleep(nanoseconds: 500_000_000)
            offerings = MockOfferings()
            offeringsLoadFailed = false
            #endif
        }
    }

    private func restorePurchases() async {
        await premium.restore()
    }

    private func close() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }

    // MARK: - Price helper

    private func price(for displayPlan: DisplayPlan) -> String {
        #if canImport(RevenueCat)
        guard let plan = displayPlan.linkedPremiumPlan,
              let offering = PremiumStore.revenueCatOfferingID.flatMap({ offerings?.all[$0] }) ?? offerings?.current else {
            return "Price unavailable"
        }
        let packageType: PackageType
        switch plan {
        case .weekly: packageType = .weekly
        case .monthly: packageType = .monthly
        case .yearly: packageType = .annual
        }
        guard let package = offering.availablePackages.first(where: {
            $0.identifier == plan.packageIdentifier ||
            $0.storeProduct.productIdentifier == plan.productIdentifier ||
            $0.packageType == packageType
        }) else {
            return "Price unavailable"
        }
        return package.localizedPriceString
        #else
        return displayPlan.price
        #endif
    }
    
    #if DEBUG
    private func loadDebugInfo() async {
        #if canImport(RevenueCat)
        var lines: [String] = []
        lines.append("— RevenueCat Debug —")
        do {
            let off = try await Purchases.shared.offerings()
            if let current = off.current {
                lines.append("Current offering: \(current.identifier)")
                for pkg in current.availablePackages {
                    lines.append(" • pkg id=\(pkg.identifier), type=\(pkg.packageType), product=\(pkg.storeProduct.productIdentifier), price=\(pkg.localizedPriceString)")
                }
            } else {
                lines.append("No current offering")
            }
            let info = try await Purchases.shared.customerInfo()
            let activeKeys = Array(info.entitlements.active.keys)
            lines.append("Active entitlements: \(activeKeys)")
            lines.append("Named entitlement active (\(PremiumStore.entitlementID)): \(info.entitlements.all[PremiumStore.entitlementID]?.isActive == true)")
        } catch {
            lines.append("Error: \(error.localizedDescription)")
        }
        await MainActor.run {
            debugText = lines.joined(separator: "\n")
            showDebug = true
        }
        #else
        await MainActor.run {
            debugText = "StoreKit (no RevenueCat) — no debug info available here."
            showDebug = true
        }
        #endif
    }
    #endif

    // MARK: - Sections

    private var topBar: some View {
        HStack {
            Button { close() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: Theme.fontSize(14), weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .buttonStyle(PressScaleButtonStyle())
            .contentShape(Rectangle())
            Spacer()
            Button("Restore") {
                Task { await restorePurchases() }
            }
            .font(.system(.subheadline, design: .rounded, weight: .semibold))
            .foregroundStyle(.secondary)
            .buttonStyle(PressScaleButtonStyle())
            .contentShape(Rectangle())
            .padding(.vertical, 8)
            .padding(.leading, 16)
            #if DEBUG
            Button("Debug") { Task { await loadDebugInfo() } }
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .buttonStyle(PressScaleButtonStyle())
                .contentShape(Rectangle())
                .padding(.vertical, 8)
                .padding(.leading, 8)
            #endif
        }
        .padding(.horizontal, Theme.pagePadding(20))
        .padding(.top, 14)
        .iPadReadableWidth()
        .padding(.bottom, 4)
    }

    private var heroSection: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Theme.heroGradient)
                    .frame(width: 108, height: 108)
                    .rotationEffect(.degrees(-5))
                    .shadow(color: Theme.primary.opacity(0.32), radius: 18, x: 0, y: 12)
                VStack(spacing: 4) {
                    Image(systemName: "figure.run.circle.fill")
                        .font(.system(size: Theme.fontSize(42), weight: .bold))
                    Text("PRO")
                        .font(.system(size: Theme.fontSize(14), weight: .heavy, design: .rounded))
                }
                .foregroundStyle(.white)
            }
            .padding(.top, 8)

            RaceTrianLogo(size: 34, stacked: false)
                .multilineTextAlignment(.center)

            VStack(spacing: 6) {
                Text("Train smarter with Premium")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundStyle(.primary)

                Text("Unlimited coaching, sharper planning, and race-ready tracking in one focused training hub.")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineSpacing(2)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 18)
        }
    }

    private var valueStrip: some View {
        HStack(spacing: 10) {
            PaywallStatPill(title: "Coach", value: "Unlimited", color: Theme.primary)
            PaywallStatPill(title: "Plans", value: "AI-built", color: Theme.secondary)
            PaywallStatPill(title: "Reports", value: "Weekly", color: Theme.accent)
        }
        .padding(6)
        .glassCard(cornerRadius: 18, tint: Theme.accent)
    }

    private var featuresList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Everything included")
                .font(.system(.headline, design: .rounded, weight: .bold))
                .padding(.horizontal, 2)

            PaywallFeatureRow(icon: "infinity",                   color: Theme.primary,
                              title: "Unlimited Alex AI Coach",   subtitle: "Ask Alex for workouts, pacing, recovery, and habit support")
            PaywallFeatureRow(icon: "calendar.badge.clock",       color: Theme.secondary,
                              title: "Adaptive Training Plans",   subtitle: "Build daily and weekly plans around your real schedule")
            PaywallFeatureRow(icon: "chart.line.uptrend.xyaxis",  color: Theme.accent,
                              title: "Performance Insights",      subtitle: "See trends across training, mood, notes, and goals")
            PaywallFeatureRow(icon: "flag.checkered",             color: Theme.rose,
                              title: "Race-Day Readiness",        subtitle: "Track events, milestones, and prep blocks clearly")
        }
    }

    private var plansSection: some View {
        VStack(spacing: 12) {
            ForEach(displayPlans) { plan in
                PlanCard(
                    plan: plan,
                    price: price(for: plan),
                    isSelected: selectedPlanID == plan.id
                ) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        selectedPlanID = plan.id
                    }
                }
            }
        }
        .padding(.top, 4)
    }

    private var hasAcceptedPurchaseRules: Bool {
        acceptedTerms && acceptedPrivacy
    }

    private var purchaseButton: some View {
        Button {
            guard hasAcceptedPurchaseRules else { return }
            Task {
                let planToPurchase: PremiumPlan
                if selectedPlanID == PremiumPlan.weekly.id {
                    planToPurchase = .weekly
                } else if selectedPlanID == PremiumPlan.monthly.id {
                    planToPurchase = .monthly
                } else if selectedPlanID == PremiumPlan.yearly.id {
                    planToPurchase = .yearly
                } else {
                    planToPurchase = .weekly // fallback
                }
                if await premium.purchase(planToPurchase) {
                    showSuccess = true
                    try? await Task.sleep(nanoseconds: 900_000_000)
                    if let onPurchaseComplete {
                        onPurchaseComplete()
                    } else {
                        close()
                    }
                }
            }
        } label: {
            ZStack {
                if premium.isPurchasing {
                    ProgressView().tint(.white)
                } else {
                    VStack(spacing: 2) {
                        Text("Start Premium")
                            .font(.system(.headline, design: .rounded, weight: .bold))
                        if let selectedPlan = displayPlans.first(where: { $0.id == selectedPlanID }) {
                            Text("\(price(for: selectedPlan)) \(selectedPlan.period)")
                                .font(.system(.caption, design: .rounded, weight: .semibold))
                                .opacity(0.9)
                        }
                    }
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(Theme.heroGradient, in: Capsule())
            .shadow(color: Theme.primary.opacity(0.5), radius: 18, x: 0, y: 10)
        }
        .disabled(premium.isPurchasing || !hasAcceptedPurchaseRules)
        .opacity(hasAcceptedPurchaseRules ? 1 : 0.55)
        .buttonStyle(PressScaleButtonStyle())
        .contentShape(Rectangle())
        .padding(.top, 4)
    }

    @ViewBuilder
    private var accountActions: some View {
        if onCreateAccount != nil || onSignIn != nil {
            VStack(spacing: 12) {
                Button {
                    onCreateAccount?()
                } label: {
                    Text("Create Account")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .foregroundStyle(Theme.primary)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 54)
                        .background(Theme.primary.opacity(0.12), in: Capsule())
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressScaleButtonStyle())

                Button("Already have an account? Sign In") {
                    onSignIn?()
                }
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(.secondary)
                .buttonStyle(PressScaleButtonStyle())
            }
        }
    }

    private var smallPrint: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "lock.fill").font(.caption2)
                Text("Secure payment via Apple")
                    .font(.system(.caption, design: .rounded))
            }
            .foregroundStyle(.secondary)

            Text("Auto-renews until cancelled. Manage or cancel anytime in Apple Settings.")
                .font(.system(.caption2, design: .rounded))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            HStack(spacing: 14) {
                Button("Terms") {
                    if let url = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") {
                        openURL(url)
                    }
                }
                Button("Privacy") {
                    showPrivacyPolicy = true
                }
            }
            .font(.system(.caption2, design: .rounded))
            .foregroundStyle(.secondary)
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(.top, 6)
    }

    private var successOverlay: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 16) {
                ZStack {
                    Circle().fill(Theme.heroGradient).frame(width: 90, height: 90)
                    Image(systemName: "checkmark")
                        .font(.system(size: Theme.fontSize(44), weight: .bold))
                        .foregroundStyle(.white)
                }
                Text("You're Premium!")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                Text("Welcome to the full experience.")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            .padding(36)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(.horizontal, 40)
        }
        .transition(.opacity)
    }
}

// MARK: - Subviews

private struct PurchaseAgreementSection: View {
    @Environment(\.openURL) private var openURL

    @Binding var acceptedTerms: Bool
    @Binding var acceptedPrivacy: Bool
    let onShowPrivacyPolicy: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Required before payment")
                .font(.system(.headline, design: .rounded, weight: .bold))

            agreementToggle(
                "I accept the Terms of Use.",
                isOn: $acceptedTerms
            )
            agreementToggle(
                "I accept the Privacy Policy.",
                isOn: $acceptedPrivacy
            )

            HStack(spacing: 16) {
                Button("Review Terms of Use") {
                    if let url = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/") {
                        openURL(url)
                    }
                }
                Button("Review Privacy Policy", action: onShowPrivacyPolicy)
            }
            .font(.system(.caption, design: .rounded, weight: .semibold))
            .foregroundStyle(Theme.primary)
            .buttonStyle(.plain)
        }
        .padding(16)
        .glassCard(cornerRadius: 18, tint: Theme.primary)
    }

    private func agreementToggle(_ title: LocalizedStringKey, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title)
                .font(.system(.footnote, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)
        }
        .tint(Theme.primary)
    }
}

private struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Privacy Policy")
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        Text("Last updated: October 24, 2023")
                            .font(.system(.subheadline, design: .rounded))
                            .foregroundStyle(.secondary)
                    }

                    PrivacyPolicySection(
                        title: "1. Information We Collect",
                        content: "When you use RaceTrian planner, we collect information you provide directly to us, such as when you create an account, enter goals, or communicate with us. This includes your name, email address, and the contents of your task lists and goals.\n\nWe also automatically collect certain information about your device and how you interact with our services, including IP address, browser type, and usage data to help us improve the experience."
                    )
                    PrivacyPolicySection(
                        title: "2. How We Use AI",
                        content: "When you allow AI data sharing and use the AI Coach, your chat messages, conversation history, date and time zone are transmitted to Supabase and OpenAI to generate personalized schedules. You can withdraw AI permission in Settings. Avoid including sensitive medical, financial or identifying information in AI messages."
                    )
                    PrivacyPolicySection(
                        title: "3. Data Security",
                        content: "We implement reasonable security measures to protect your personal information from unauthorized access, alteration, or disclosure. However, no data transmission over the internet is completely secure, and we cannot guarantee absolute security."
                    )
                    PrivacyPolicySection(
                        title: "4. Sharing of Information",
                        content: "RaceTrian uses Apple for App Store purchases, RevenueCat for subscription management, Supabase for backend services and OpenAI for AI-generated schedules. These services process information according to their applicable privacy policies."
                    )
                    PrivacyPolicySection(
                        title: "5. Your Rights",
                        content: "You have the right to access, correct, or delete your personal data. You can manage your information from your Account Settings or by contacting our support team. Upon account deletion, your data will be permanently removed from our active servers within 30 days."
                    )
                    PrivacyPolicySection(
                        title: "6. Contact Us",
                        content: "If you have questions or concerns about this Privacy Policy, please contact us at privacy@racetrian.com."
                    )
                }
                .padding(22)
                .frame(maxWidth: 720, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("Privacy Policy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct PrivacyPolicySection: View {
    let title: LocalizedStringKey
    let content: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(.headline, design: .rounded, weight: .bold))
            Text(content)
                .font(.system(.body, design: .rounded))
                .foregroundStyle(.secondary)
                .lineSpacing(3)
        }
    }
}

private struct PaywallStatPill: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
            Text(title)
                .font(.system(.caption2, design: .rounded, weight: .semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 54)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct PaywallFeatureRow: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(color.opacity(0.18))
                    .frame(width: 46, height: 46)
                Image(systemName: icon)
                    .font(.system(size: Theme.fontSize(20), weight: .semibold))
                    .foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(.subheadline, design: .rounded, weight: .semibold))
                Text(subtitle).font(.system(.caption, design: .rounded)).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Theme.primary)
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.3), lineWidth: 1)
        )
    }
}

private struct PlanCard: View {
    let plan: PaywallView.DisplayPlan
    let price: String
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(isSelected ? Theme.primary : Color.secondary.opacity(0.4), lineWidth: 2)
                        .frame(width: 24, height: 24)
                    if isSelected {
                        Circle().fill(Theme.primary).frame(width: 14, height: 14)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(plan.title)
                            .font(.system(.headline, design: .rounded, weight: .bold))
                        if let badge = plan.savingsBadge {
                            Text(badge)
                                .font(.system(.caption2, design: .rounded, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Theme.accent, in: Capsule())
                        }
                    }
                    Text(plan.subtitle)
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 0) {
                    Text(price)
                        .font(.system(.title3, design: .rounded, weight: .bold))
                    Text(plan.period)
                        .font(.system(.caption2, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(16)
            .contentShape(Rectangle())
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(isSelected ? Theme.primary : Color.white.opacity(0.3), lineWidth: isSelected ? 2 : 1)
            )
            .shadow(color: isSelected ? Theme.primary.opacity(0.25) : .clear, radius: 12, x: 0, y: 6)
        }
        .buttonStyle(.plain)
    }
}

#Preview { PaywallView() }

// MARK: - Mock Types (for when RevenueCat is not available)

#if !canImport(RevenueCat)
struct MockOfferings {
    var current: MockOffering? { MockOffering() }
    var all: [String: MockOffering] { [:] }
}

struct MockOffering {
    var availablePackages: [MockPackage] { [] }
}

struct MockPackage {
    var packageType: String { "" }
    var localizedPriceString: String { "" }
}
#endif

