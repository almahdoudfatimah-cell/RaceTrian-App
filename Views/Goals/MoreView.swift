import SwiftUI

struct MoreTabView: View {
    @ObservedObject private var auth = AuthManager.shared
    @Environment(\.colorScheme) private var scheme
    
    public var body: some View {
        NavigationStack {
            ZStack {
                PaperBackground()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Profile Section
                        profileCard

                        AppleHealthSection()

                        // Main Tools
                        MoreMainToolsSection()
                        
                        // Settings Section
                        settingsCard
                        
                        // Sign Out
                        if auth.isSignedIn {
                            signOutButton
                        }
                        
                        Color.clear.frame(height: 24)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                }
            }
            .navigationTitle("More")
            .navigationBarTitleDisplayMode(.inline)
        }.appPageTheme()
    }
    
    // MARK: - Profile Card
    
    private var profileCard: some View {
        VStack(spacing: 16) {
            // Avatar
            ZStack {
                Circle()
                    .fill(Theme.heroGradient)
                    .frame(width: 80, height: 80)
                
                Image(systemName: "person.fill")
                    .font(.system(size: Theme.fontSize(36), weight: .semibold))
                    .foregroundStyle(.white)
            }
            
            VStack(spacing: 4) {
                Text(auth.currentDisplayName)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                
                if let email = auth.currentEmail {
                    Text(email)
                        .font(.system(.subheadline, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                }
                
                if auth.isGuest {
                    Text("Guest Account")
                        .font(.system(.caption, design: .rounded, weight: .medium))
                        .foregroundStyle(Theme.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Theme.secondary.opacity(0.15), in: Capsule())
                        .padding(.top, 4)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
    }
    
    // MARK: - Settings Card
    
    private var settingsCard: some View {
        VStack(spacing: 0) {
            settingRow(icon: "bell.fill", title: "Notifications", color: Theme.primary)
            Divider().padding(.leading, 50)
            settingRow(icon: "lock.fill", title: "Privacy", color: Theme.secondary)
            Divider().padding(.leading, 50)
            settingRow(icon: "info.circle.fill", title: "About", color: Theme.accent)
        }
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
    }
    
    private func settingRow(
        icon: String,
        title: String,
        color: Color,
        action: @escaping () -> Void = {}
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(color.opacity(0.12))
                        .frame(width: 36, height: 36)
                    
                    Image(systemName: icon)
                        .font(.system(size: Theme.fontSize(16), weight: .semibold))
                        .foregroundStyle(color)
                }
                
                Text(title)
                    .font(.system(.body, design: .rounded, weight: .medium))
                    .foregroundStyle(.black)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: Theme.fontSize(14), weight: .semibold))
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
    }
    
    // MARK: - Sign Out Button
    
    private var signOutButton: some View {
        Button {
            withAnimation {
                auth.signOut()
            }
        } label: {
            Text("Sign Out")
                .font(.system(.body, design: .rounded, weight: .semibold))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.red, in: Capsule())
        }
        .buttonStyle(PressScaleButtonStyle())
        .shadow(color: Color.red.opacity(0.3), radius: 12, x: 0, y: 4)
    }
}

struct AppleHealthSection: View {
    @State private var healthKit = HealthKitManager.shared
    @State private var showingPermissionInstructions = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Apple Health", systemImage: "heart.fill")
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(Theme.textPrimary)

            Text("HealthKit Integration")
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)

            Text("RaceTrian uses Apple Health (HealthKit) to access authorized health and fitness information and support workout tracking.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)

            Button {
                Task { await healthKit.requestAuthorization() }
            } label: {
                Text(healthKit.isRequestingAuthorization ? "Requesting access…" : "Health permissions")
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
            }
            .disabled(healthKit.isRequestingAuthorization || !healthKit.isAvailable)

            Button("Manage existing permissions") {
                showingPermissionInstructions = true
            }
            .font(.system(.subheadline, design: .rounded, weight: .semibold))

            if !healthKit.isAvailable {
                Text("Apple Health is unavailable on this device.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }

            if let errorMessage = healthKit.errorMessage, healthKit.isAvailable {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }

            if healthKit.permissionsAlreadyRequested {
                Text("Permissions have already been requested. To change them, open the Health app, tap your profile picture, then Apps and Services → RaceTrian.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textPrimary)
            }

        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
        .alert("Manage Health Permissions", isPresented: $showingPermissionInstructions) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Open the Health app, tap your profile picture, then Apps and Services → RaceTrian. Choose which health data RaceTrian can access.")
        }
    }
}

private struct MoreMainToolsSection: View {
    var body: some View {
        VStack(spacing: 0) {
            mainToolRow(
                title: "Projects",
                systemImage: "folder.badge.gearshape",
                tint: .orange,
                destination: ProjectsView()
            )
            divider
            mainToolRow(
                title: "Coach",
                systemImage: "sparkles",
                tint: .purple,
                destination: CoachView()
            )
            divider
            mainToolRow(
                title: "Diary",
                systemImage: "book.closed.fill",
                tint: .brown,
                destination: DiaryView()
            )
            divider
            mainToolRow(
                title: "Notes",
                systemImage: "note.text",
                tint: .yellow,
                destination: NotesView()
            )
            divider
            mainToolRow(
                title: "Affirmations",
                systemImage: "sparkles.rectangle.stack.fill",
                tint: .pink,
                destination: AffirmationsView()
            )
            divider
            mainToolRow(
                title: "Profile",
                systemImage: "person.crop.circle.fill",
                tint: .indigo,
                destination: ProfileView()
            )
        }
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
    }

    private var divider: some View {
        Divider().padding(.leading, 50)
    }

    private func mainToolRow<Destination: View>(
        title: LocalizedStringKey,
        systemImage: String,
        tint: Color,
        destination: Destination
    ) -> some View {
        NavigationLink {
            destination
        } label: {
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(tint.opacity(0.12))
                    .frame(width: 36, height: 36)
                    .overlay {
                        Image(systemName: systemImage)
                            .font(.system(size: Theme.fontSize(16), weight: .semibold))
                            .foregroundStyle(tint)
                    }

                Text(title)
                    .font(.system(.body, design: .rounded, weight: .medium))
                    .foregroundStyle(Theme.textPrimary)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: Theme.fontSize(14), weight: .semibold))
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    MoreTabView()
}
