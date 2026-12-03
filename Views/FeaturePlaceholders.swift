import SwiftUI
import Observation
import AVFoundation

#if !os(watchOS)

struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color

    @State private var completedItems: Set<String> = []
    @State private var note = ""
    @State private var savedNotes: [String] = []

    var body: some View {
        ZStack {
            PaperBackground()

            ScrollView {
                VStack(spacing: 18) {
                    featureHeader
                    metrics
                    actionChecklist
                    quickLog
                    recentActivity
                }
                .padding(18)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .appPageTheme()
    }

    private var featureHeader: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: Theme.fontSize(32), weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 72, height: 72)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 22))

            Text(title)
                .font(.title2.bold())
                .foregroundStyle(.primary)

            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(22)
        .glassCard(cornerRadius: 22, tint: color)
    }

    private var metrics: some View {
        HStack(spacing: 10) {
            ForEach(Array(metricItems.enumerated()), id: \.offset) { _, metric in
                VStack(spacing: 5) {
                    Text(metric.value)
                        .font(.system(size: Theme.fontSize(19), weight: .bold, design: .rounded))
                        .foregroundStyle(color)
                    Text(metric.label)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .glassCard(cornerRadius: 16)
            }
        }
    }

    private var actionChecklist: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today")
                .font(.headline)
                .foregroundStyle(.primary)

            ForEach(actionItems, id: \.self) { item in
                Button {
                    if completedItems.contains(item) {
                        completedItems.remove(item)
                    } else {
                        completedItems.insert(item)
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: completedItems.contains(item) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(completedItems.contains(item) ? .green : color)
                        Text(item)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.black)
                            .strikethrough(completedItems.contains(item))
                        Spacer()
                    }
                    .padding(14)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .glassCard()
    }

    private var quickLog: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Log")
                .font(.headline)
                .foregroundStyle(.primary)

            TextField("Add a \(title) note", text: $note, axis: .vertical)
                .lineLimit(2...4)
                .textFieldStyle(.roundedBorder)

            Button {
                let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmedNote.isEmpty else { return }
                savedNotes.insert(trimmedNote, at: 0)
                note = ""
            } label: {
                Label("Save Entry", systemImage: "plus.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(color.gradient, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .disabled(note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.55 : 1)
        }
        .padding(16)
        .glassCard()
    }

    private var recentActivity: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Activity")
                .font(.headline)
                .foregroundStyle(.primary)

            if savedNotes.isEmpty {
                Label("Your new entries will appear here.", systemImage: "clock")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(savedNotes, id: \.self) { entry in
                    Label(entry, systemImage: "checkmark.seal.fill")
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .glassCard()
    }

    private var metricItems: [(value: String, label: String)] {
        let lowerTitle = title.lowercased()
        if lowerTitle.contains("water") || lowerTitle.contains("hydration") {
            return [("1.8 L", "Today"), ("2.5 L", "Goal"), ("72%", "Complete")]
        } else if lowerTitle.contains("sleep") || lowerTitle.contains("recovery") || lowerTitle.contains("wellness") {
            return [("82", "Score"), ("7.6 h", "Rest"), ("Good", "Status")]
        } else if lowerTitle.contains("pace") || lowerTitle.contains("cardio") || lowerTitle.contains("training") || lowerTitle.contains("activity") {
            return [("5:24", "Avg Pace"), ("42 min", "Active"), ("4", "Sessions")]
        } else if lowerTitle.contains("meal") || lowerTitle.contains("macro") || lowerTitle.contains("supplement") {
            return [("1,840", "Calories"), ("118 g", "Protein"), ("3", "Meals")]
        } else if lowerTitle.contains("friend") || lowerTitle.contains("community") || lowerTitle.contains("social") || lowerTitle.contains("group") {
            return [("24", "Friends"), ("8", "Updates"), ("3", "Groups")]
        } else if lowerTitle.contains("achievement") || lowerTitle.contains("streak") || lowerTitle.contains("challenge") {
            return [("12", "Completed"), ("7 days", "Streak"), ("3", "Active")]
        } else {
            return [("3", "This Week"), ("78%", "Progress"), ("Today", "Updated")]
        }
    }

    private var actionItems: [String] {
        switch title {
        case "Calorie Tracker":
            return ["Log breakfast or a snack", "Record calories burned", "Balance today's calorie budget"]
        case "Heart Rate Monitor":
            return ["Check resting heart rate", "Review workout heart-rate zones", "Compare the latest pulse trend"]
        case "Progress Charts":
            return ["Compare training volume", "Inspect the four-week trend", "Choose a metric to improve"]
        case "Weight Tracking":
            return ["Record today's weight", "View the monthly weight trend", "Update the target range"]
        case "Body Fat Tracker":
            return ["Add a body-fat reading", "Compare recent measurements", "Review the composition trend"]
        case "Workout Duration":
            return ["Log active minutes", "Compare session lengths", "Set a weekly duration target"]
        case "Personal Records":
            return ["Add a new personal best", "Compare your top results", "Choose the next record to chase"]
        case "Activity Breakdown":
            return ["Explore time by activity", "Compare cardio and strength", "Balance next week's schedule"]
        case "Pace Analysis":
            return ["Inspect your latest splits", "Compare easy and tempo pace", "Set a target pace"]
        case "VO₂ Max Teacher":
            return ["Learn what VO₂ max means", "Review the latest estimate", "Plan a cardio-building session"]
        case "Hydration Log":
            return ["Log a glass of water", "Check today's remaining amount", "Schedule the next drink reminder"]
        case "Cardio Stats":
            return ["Review cardio minutes", "Compare intensity zones", "Plan the next aerobic workout"]
        case "Energy Levels":
            return ["Rate your morning energy", "Note an afternoon change", "Compare energy with sleep"]
        case "Weekly Summary":
            return ["Review completed workouts", "Compare this week with last week", "Plan next week's focus"]
        case "Sleep Quality":
            return ["Rate last night's sleep", "Review bedtime consistency", "Choose tonight's sleep goal"]
        case "Activity Rings":
            return ["Check today's ring progress", "Complete remaining movement", "Adjust the daily targets"]
        case "Smart Insights":
            return ["Read today's recommendation", "Explore a detected pattern", "Apply an insight to your plan"]
        case "Sleep Teacher":
            return ["Start today's sleep lesson", "Review your bedtime routine", "Practice a wind-down habit"]
        case "Body Metrics":
            return ["Add a body measurement", "Compare recent health values", "Choose a metric to follow"]
        case "Meditation":
            return ["Start a five-minute meditation", "Choose a focus session", "Record how you feel afterward"]
        case "Mental Health":
            return ["Complete a private mood check-in", "Write one reflection", "Choose a wellbeing activity"]
        case "Supplements & Vitamins":
            return ["Log today's supplements", "Check the next scheduled dose", "Review supplement consistency"]
        case "Injury Log":
            return ["Record pain or discomfort", "Update an injury status", "Add a recovery note"]
        case "Wellness Score":
            return ["Complete the wellness check-in", "Review your score factors", "Choose one improvement for today"]
        case "Breathing Exercises":
            return ["Begin box breathing", "Try a calming breath session", "Record your stress level afterward"]
        case "Yoga & Stretching":
            return ["Start a mobility flow", "Stretch the tightest area", "Save a favorite routine"]
        case "Health Trends":
            return ["Explore the monthly trend", "Compare sleep and activity", "Review a changing health metric"]
        case "Water Intake":
            return ["Add 250 ml of water", "Check today's hydration target", "Set an evening reminder"]
        case "Meal Planning":
            return ["Plan tomorrow's breakfast", "Build a balanced dinner", "Create the grocery list"]
        case "Affirmations":
            return ["Read today's affirmation", "Write a personal affirmation", "Save one for training days"]
        case "Study Guides":
            return ["Open the next study topic", "Complete a knowledge check", "Bookmark a useful guide"]
        case "Achievements":
            return ["View the newest achievement", "Check the next milestone", "Celebrate a completed challenge"]
        case "Community Stories":
            return ["Read a featured athlete story", "Save an inspiring story", "Share your own experience"]
        case "Weather Forecast":
            return ["Check hourly training conditions", "Review wind and rain", "Choose the safest workout time"]
        case "Route Planner":
            return ["Create a new training route", "Review distance and terrain", "Save the route for later"]
        case "Leaderboards":
            return ["Check your current rank", "Compare this week's points", "Join the next challenge"]
        case "Friends":
            return ["Find an athlete to follow", "Review friend requests", "Encourage a friend's workout"]
        case "Community Chat":
            return ["Open the latest conversation", "Ask the community a question", "Share a useful training tip"]
        case "Group Challenges":
            return ["Join an active team challenge", "Check your team's progress", "Invite a teammate"]
        case "Training Groups":
            return ["Discover a local training group", "Review upcoming group sessions", "Create a new workout group"]
        case "Challenges":
            return ["Choose a monthly challenge", "Log progress toward the target", "Claim a completed milestone"]
        default:
            break
        }

        let lowerTitle = title.lowercased()
        if lowerTitle.contains("water") || lowerTitle.contains("hydration") {
            return ["Drink 250 ml now", "Set the next reminder", "Reach today's hydration goal"]
        } else if lowerTitle.contains("sleep") {
            return ["Log last night's sleep", "Review sleep stages", "Set tonight's bedtime"]
        } else if lowerTitle.contains("recovery") || lowerTitle.contains("wellness") || lowerTitle.contains("energy") {
            return ["Complete today's check-in", "Review readiness signals", "Choose a recovery activity"]
        } else if lowerTitle.contains("pace") || lowerTitle.contains("cardio") || lowerTitle.contains("elevation") || lowerTitle.contains("zone") {
            return ["Review the latest workout", "Compare this week's result", "Set the next performance target"]
        } else if lowerTitle.contains("meal") || lowerTitle.contains("macro") || lowerTitle.contains("supplement") {
            return ["Plan the next meal", "Log today's nutrition", "Review daily targets"]
        } else if lowerTitle.contains("yoga") || lowerTitle.contains("flexibility") || lowerTitle.contains("breathing") {
            return ["Start a guided session", "Complete the daily routine", "Log comfort and mobility"]
        } else if lowerTitle.contains("article") || lowerTitle.contains("video") || lowerTitle.contains("guide") || lowerTitle.contains("card") || lowerTitle.contains("learning") {
            return ["Continue the featured lesson", "Save an item for later", "Complete today's learning goal"]
        } else if lowerTitle.contains("friend") || lowerTitle.contains("community") || lowerTitle.contains("social") || lowerTitle.contains("group") {
            return ["View the latest updates", "Encourage a teammate", "Share today's progress"]
        } else if lowerTitle.contains("route") || lowerTitle.contains("location") || lowerTitle.contains("weather") || lowerTitle.contains("sunrise") {
            return ["Review today's conditions", "Choose a safe training window", "Save the next route"]
        } else {
            return ["Open \(title) details", "Record today's update", "Choose the next action"]
        }
    }
}

struct AIInsightCard: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label {
                Text("Open AI Planner")
            } icon: {
                Image("iPhone App")
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .accessibilityHidden(true)
            }
        }
    }
}

struct AIPlannerSheet: View {
    var body: some View { PlaceholderView(title: "AI Planner", subtitle: "Coming soon", icon: "sparkles") }
}

struct TrainingLogView: View {
    var body: some View {
        TrainingFeatureDashboard(
            title: "Training Log",
            subtitle: "Record workouts, results, and session notes",
            icon: "dumbbell.fill",
            color: Theme.rose,
            focusItems: ["Log today's workout", "Add sets or distance", "Write a recovery note"]
        )
    }
}

struct TrainingCalendarView: View {
    var body: some View {
        TrainingFeatureDashboard(
            title: "Training Calendar",
            subtitle: "Organize upcoming sessions and race preparation",
            icon: "calendar.badge.clock",
            color: .blue,
            focusItems: ["Schedule the next session", "Review this week's load", "Plan a recovery day"]
        )
    }
}

struct IntervalTrainingView: View {
    var body: some View {
        TrainingFeatureDashboard(
            title: "Interval Training",
            subtitle: "Build speed with structured work and recovery",
            icon: "timer",
            color: Theme.primary,
            focusItems: ["Warm up for 10 minutes", "Complete the interval set", "Cool down and stretch"]
        )
    }
}

struct RecoveryTrackerView: View {
    var body: some View {
        TrainingFeatureDashboard(
            title: "Recovery Tracker",
            subtitle: "Balance effort, rest, sleep, and mobility",
            icon: "heart.circle.fill",
            color: Theme.secondary,
            focusItems: ["Check energy level", "Complete mobility work", "Plan tonight's sleep"]
        )
    }
}

struct TrainingGoalsView: View {
    var body: some View {
        TrainingFeatureDashboard(
            title: "Training Goals",
            subtitle: "Turn your season targets into daily actions",
            icon: "target",
            color: .purple,
            focusItems: ["Choose the main goal", "Set a measurable milestone", "Log today's progress"]
        )
    }
}

struct ExerciseLibraryView: View {
    var body: some View {
        TrainingFeatureDashboard(
            title: "Exercise Library",
            subtitle: "Training videos and form guides for strength, mobility, and cardio",
            icon: "play.rectangle.fill",
            color: .teal,
            focusItems: ["Watch: Squat and lower-body form", "Watch: Push and upper-body form", "Watch: Core stability and mobility"]
        )
    }
}

struct WorkoutPlansView: View {
    var body: some View {
        TrainingFeatureDashboard(
            title: "Workout Plans",
            subtitle: "Create a balanced plan for your current goal",
            icon: "list.clipboard.fill",
            color: .indigo,
            focusItems: ["Beginner 5K · 8 weeks", "Strength foundation · 4 weeks", "Balanced fitness · 6 weeks"]
        )
    }
}

struct PerformanceTrackingView: View {
    var body: some View { PerformanceGoalsScreen() }
}

struct WorkoutLoggerView: View {
    var body: some View { WorkoutSessionsScreen() }
}

struct CalorieTrackerView: View {
    var body: some View { EmptyStateView(icon: "flame.fill", title: "Calorie Tracker", subtitle: "Track calories eaten, burned, and remaining", color: .orange) }
}

struct StepsCounterView: View {
    var body: some View { LiveStepsScreen() }
}

struct HeartRateMonitorView: View {
    var body: some View { EmptyStateView(icon: "heart.fill", title: "Heart Rate Monitor", subtitle: "Review resting heart rate, workout effort, and trends", color: .pink) }
}

struct StrengthProgressView: View {
    var body: some View { StrengthLevelsScreen() }
}

struct DistanceTrackerView: View {
    var body: some View { DistanceMapScreen() }
}

struct ProgressChartsView: View {
    var body: some View { EmptyStateView(icon: "chart.line.uptrend.xyaxis", title: "Progress Charts", subtitle: "Compare your weekly training and performance trends", color: .blue) }
}

struct WeightTrackingView: View {
    var body: some View { EmptyStateView(icon: "scalemass.fill", title: "Weight Tracking", subtitle: "Log weight and monitor long-term changes", color: .orange) }
}

struct BodyFatTrackerView: View {
    var body: some View { EmptyStateView(icon: "percent", title: "Body Fat Tracker", subtitle: "Record body composition and review progress", color: .pink) }
}

struct MeasurementsView: View {
    var body: some View { PlaceholderView(title: "Measurements", subtitle: "Coming soon", icon: "sparkles") }
}

struct WorkoutDurationView: View {
    var body: some View { EmptyStateView(icon: "clock.arrow.circlepath", title: "Workout Duration", subtitle: "Track active minutes and session duration", color: .purple) }
}

struct PersonalRecordsView: View {
    var body: some View { EmptyStateView(icon: "trophy.fill", title: "Personal Records", subtitle: "Save your best pace, distance, power, and strength results", color: .yellow) }
}

struct ActivityBreakdownView: View {
    var body: some View { EmptyStateView(icon: "chart.pie.fill", title: "Activity Breakdown", subtitle: "See how your training time is distributed", color: .mint) }
}

struct VO2MaxTrackerView: View {
    var body: some View { EmptyStateView(icon: "wind", title: "VO₂ Max Teacher", subtitle: "Learn about and monitor your cardio fitness estimate", color: .cyan) }
}

struct NutritionView: View {
    var body: some View { CoachView() }
}

struct SleepTrackerView: View {
    var body: some View { EmptyStateView(icon: "bed.double.fill", title: "Sleep Teacher", subtitle: "Learn better sleep habits and track nightly recovery", color: .indigo) }
}

struct BodyMetricsView: View {
    var body: some View { EmptyStateView(icon: "heart.text.square.fill", title: "Body Metrics", subtitle: "Review weight, heart rate, and body trends", color: .pink) }
}

struct MeditationView: View {
    var body: some View { EmptyStateView(icon: "figure.mind.and.body", title: "Meditation", subtitle: "Guided mindfulness sessions for focus and recovery", color: .blue) }
}

struct MentalHealthView: View {
    var body: some View { EmptyStateView(icon: "brain.fill", title: "Mental Health", subtitle: "Private mood check-ins, reflections, and wellbeing habits", color: .purple) }
}

struct ShoeTrackerView: View {
    var body: some View { PlaceholderView(title: "Shoe Tracker", subtitle: "Coming soon", icon: "sparkles") }
}

struct BikeMaintenanceView: View {
    var body: some View { PlaceholderView(title: "Bike Maintenance", subtitle: "Coming soon", icon: "sparkles") }
}

struct DeviceSyncView: View {
    var body: some View { PlaceholderView(title: "Device Sync", subtitle: "Coming soon", icon: "sparkles") }
}

struct PremiumMembershipView: View {
    var body: some View { PlaceholderView(title: "Premium Membership", subtitle: "Coming soon", icon: "sparkles") }
}

struct AdvancedAnalyticsView: View {
    var body: some View { PlaceholderView(title: "Advanced Analytics", subtitle: "Coming soon", icon: "sparkles") }
}

struct FriendsView: View {
    var body: some View {
        EmptyStateView(
            icon: "person.2.fill",
            title: "Friends",
            subtitle: "Connect with athletes, follow their progress, and train together",
            color: .blue
        )
        .navigationTitle("Friends")
    }
}

struct LeaderboardsView: View {
    var body: some View {
        EmptyStateView(
            icon: "trophy.fill",
            title: "Leaderboards",
            subtitle: "Track weekly points, completed sessions, streaks, and community ranking",
            color: .yellow
        )
    }
}

struct PrivacySettingsView: View {
    @AppStorage("privacy.analytics") private var analytics = false
    @AppStorage("privacy.personalizedInsights") private var personalizedInsights = true
    @AppStorage("privacy.shareDiagnostics") private var shareDiagnostics = false

    var body: some View {
        SettingsPageLayout {
            SettingsPageHeader(icon: "lock.shield.fill", title: "Privacy", subtitle: "Control how your information is used", color: .green)
            SettingsCard(title: "Data Controls") {
                Toggle("Personalized Insights", isOn: $personalizedInsights)
                Divider()
                Toggle("Anonymous Analytics", isOn: $analytics)
                Divider()
                Toggle("Share Diagnostics", isOn: $shareDiagnostics)
            }
            SettingsCard(title: "Your Data") {
                Label("Your training records stay private unless you choose to share them.", systemImage: "checkmark.shield.fill")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Privacy")
    }
}

struct TrainingFeatureDashboard: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let focusItems: [String]
    
    @State private var completedItems: Set<Int> = []
    @State private var logText = ""
    @State private var activityLog: [TrainingActivityEntry] = []
    
    var body: some View {
        ZStack {
            PaperBackground()
            
            ScrollView {
                VStack(spacing: 18) {
                    TrainingFeatureHero(
                        title: title,
                        subtitle: subtitle,
                        icon: icon,
                        color: color,
                        completedCount: completedItems.count,
                        totalCount: focusItems.count
                    )
                    
                    TrainingFocusCard(
                        items: focusItems,
                        completedItems: $completedItems,
                        color: color
                    )

                    TrainingProgramContent(title: title, color: color)
                    
                    TrainingQuickLog(
                        text: $logText,
                        entries: $activityLog,
                        color: color
                    )
                }
                .padding()
                .padding(.bottom, 24)
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .appPageTheme()
    }
}

private struct TrainingContentItem: Identifiable {
    let title: String
    let detail: String
    let duration: String
    let icon: String
    let steps: [String]
    let videoURL: URL?

    var id: String { title }
}

private struct TrainingProgramContent: View {
    let title: String
    let color: Color
    @State private var selectedItem: TrainingContentItem?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(sectionTitle, systemImage: sectionIcon)
                    .font(.headline)
                    .foregroundStyle(color)
                Spacer()
                Text("\(items.count) options")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 230), spacing: 12)], spacing: 12) {
                ForEach(items) { item in
                    Button {
                        selectedItem = item
                    } label: {
                        TrainingContentCard(item: item, color: color)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(18)
        .glassCard(cornerRadius: 20, tint: color)
        .sheet(item: $selectedItem) { item in
            TrainingContentDetail(item: item, color: color)
        }
    }

    private var sectionTitle: String {
        title == "Exercise Library" ? "Training videos" : "Recommended content"
    }

    private var sectionIcon: String {
        title == "Exercise Library" ? "play.rectangle.fill" : "list.bullet.clipboard.fill"
    }

    private var items: [TrainingContentItem] {
        TrainingContentLibrary.items(for: title)
    }
}

private struct TrainingContentCard: View {
    let item: TrainingContentItem
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.icon)
                .font(.title3.bold())
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 13))

            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                Text(item.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Label(item.duration, systemImage: "clock")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(color)
            }

            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.tertiary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct TrainingContentDetail: View {
    let item: TrainingContentItem
    let color: Color
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Label(item.title, systemImage: item.icon)
                        .font(.title2.bold())
                        .foregroundStyle(color)

                    Text(item.detail)
                        .font(.body)

                    Label(item.duration, systemImage: "clock.fill")
                        .font(.subheadline.bold())

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Session guide")
                            .font(.headline)
                        ForEach(Array(item.steps.enumerated()), id: \.offset) { index, step in
                            HStack(alignment: .top, spacing: 12) {
                                Text("\(index + 1)")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 26, height: 26)
                                    .background(color, in: Circle())
                                Text(step)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }

                    if let videoURL = item.videoURL {
                        Link(destination: videoURL) {
                            Label("Watch training video", systemImage: "play.rectangle.fill")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(color.gradient, in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("Training Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private enum TrainingContentLibrary {
    static func items(for title: String) -> [TrainingContentItem] {
        switch title {
        case "Training Log":
            return content([
                ("Run log", "Record distance, pace, effort, and conditions", "2 min", "figure.run", ["Enter distance and duration", "Rate your effort from 1–10", "Add a short session note"]),
                ("Strength log", "Track exercises, sets, reps, and load", "3 min", "dumbbell.fill", ["Choose each exercise", "Record sets, reps, and weight", "Save a recovery note"]),
                ("Swim or ride log", "Capture distance, splits, power, or stroke notes", "3 min", "figure.outdoor.cycle", ["Choose the activity", "Add distance and elapsed time", "Record technique or equipment notes"])
            ])
        case "Training Calendar":
            return content([
                ("Monday · Easy", "Aerobic base and movement quality", "35 min", "calendar", ["10-minute easy warm-up", "20 minutes comfortable aerobic work", "5-minute mobility cooldown"]),
                ("Wednesday · Quality", "Focused speed or strength session", "50 min", "bolt.fill", ["Complete a progressive warm-up", "Perform the main quality set", "Log effort and recovery"]),
                ("Saturday · Endurance", "Long, controlled endurance session", "75 min", "figure.run", ["Start at conversational effort", "Fuel and hydrate as planned", "Finish with 10 easy minutes"])
            ])
        case "Interval Training":
            return content([
                ("6 × 400 m", "Fast repetitions with controlled recovery", "45 min", "timer", ["Warm up for 12 minutes", "Run 6 × 400 m at 5K effort with 90 seconds easy", "Cool down for 10 minutes"]),
                ("10 × 1 minute", "Short intervals for speed and power", "35 min", "bolt.heart.fill", ["Warm up for 10 minutes", "Alternate 1 minute hard and 1 minute easy", "Cool down for 5 minutes"]),
                ("4 × 4 minutes", "Aerobic-power intervals", "50 min", "waveform.path.ecg", ["Warm up gradually", "Complete 4 hard efforts with 3-minute recoveries", "Finish with easy movement"])
            ])
        case "Recovery Tracker":
            return content([
                ("Morning readiness", "Check sleep, soreness, mood, and energy", "2 min", "sunrise.fill", ["Rate sleep quality", "Check muscle soreness", "Choose today's training intensity"]),
                ("Mobility reset", "Full-body recovery sequence", "12 min", "figure.flexibility", ["Breathe slowly for 2 minutes", "Mobilize hips and shoulders", "Finish with gentle stretching"]),
                ("Recovery plan", "Prepare hydration, food, and sleep", "5 min", "bed.double.fill", ["Set a hydration target", "Plan a recovery meal", "Choose tonight's bedtime"])
            ])
        case "Training Goals":
            return content([
                ("Race goal", "Create a measurable event target", "5 min", "flag.checkered", ["Choose the event and date", "Set the target result", "Define monthly milestones"]),
                ("Consistency goal", "Build a sustainable weekly routine", "4 min", "calendar.badge.checkmark", ["Choose sessions per week", "Set a minimum session duration", "Add a recovery-day rule"]),
                ("Performance goal", "Improve pace, power, or strength", "5 min", "target", ["Record your current level", "Choose a measurable target", "Set the next test date"])
            ])
        case "Exercise Library":
            return videoContent()
        case "Workout Plans":
            return content([
                ("Beginner 5K", "Three runs per week with gradual progression", "8 weeks", "figure.run", ["Week 1–2: run-walk foundation", "Week 3–5: continuous easy running", "Week 6–8: endurance and 5K preparation"]),
                ("Strength Foundation", "Full-body strength for new lifters", "4 weeks", "dumbbell.fill", ["Day 1: squat, push, and core", "Day 2: hinge, pull, and carry", "Progress load only with good form"]),
                ("Balanced Fitness", "Strength, cardio, mobility, and recovery", "6 weeks", "figure.mixed.cardio", ["Two strength sessions", "Two cardio sessions", "One mobility session and two recovery days"])
            ])
        case "Running Coach":
            return content([
                ("Easy run", "Conversational aerobic development", "35 min", "figure.run", ["Run at an easy talking pace", "Keep shoulders and hands relaxed", "Finish with four short strides"]),
                ("Tempo run", "Controlled threshold development", "45 min", "speedometer", ["Warm up for 12 minutes", "Run 20 minutes at comfortably hard effort", "Cool down for 10 minutes"]),
                ("Long run", "Build endurance and fueling confidence", "75 min", "map.fill", ["Keep the first half very easy", "Practice hydration and fueling", "Log pace and effort afterward"])
            ])
        case "Swim Training":
            return content([
                ("Technique session", "Improve body position and stroke timing", "40 min", "water.waves", ["200 m easy warm-up", "8 × 25 m technique drills", "6 × 100 m smooth swimming"]),
                ("Endurance swim", "Build sustainable pool fitness", "50 min", "figure.pool.swim", ["300 m progressive warm-up", "3 × 400 m steady with 60 seconds rest", "200 m easy cooldown"]),
                ("Speed set", "Short, fast repetitions with good form", "45 min", "bolt.fill", ["300 m warm-up", "12 × 50 m fast with 30 seconds rest", "200 m relaxed cooldown"])
            ])
        case "Cycling Coach":
            return content([
                ("Endurance ride", "Comfortable aerobic mileage", "60 min", "bicycle", ["Ride easily for 15 minutes", "Hold steady endurance effort for 35 minutes", "Spin easily for 10 minutes"]),
                ("Hill repeats", "Develop climbing strength", "50 min", "mountain.2.fill", ["Warm up for 15 minutes", "Complete 5 × 3-minute climbs", "Recover fully between repeats"]),
                ("Indoor power", "Structured trainer workout", "45 min", "bolt.fill", ["10-minute ramp warm-up", "3 × 8 minutes at strong steady power", "Cool down for 8 minutes"])
            ])
        case "Functional Training":
            return content([
                ("Full-body circuit", "Strength and work capacity", "35 min", "figure.strengthtraining.functional", ["3 rounds of squat and push", "3 rounds of hinge and pull", "Finish with loaded carries"]),
                ("Mobility and core", "Movement quality and trunk control", "25 min", "figure.core.training", ["Hip and shoulder mobility", "Dead bug and side plank series", "Controlled rotation work"]),
                ("Power session", "Safe explosive movement practice", "30 min", "bolt.fill", ["Dynamic movement preparation", "Low-volume jumps and medicine-ball throws", "Finish before speed decreases"])
            ])
        default:
            return content([
                ("Foundation session", "Build consistency with controlled training", "30 min", "figure.mixed.cardio", ["Complete the warm-up", "Perform the main session", "Log effort and notes"]),
                ("Progression session", "Add a small, sustainable challenge", "40 min", "arrow.up.right", ["Review the previous result", "Increase only one variable", "Monitor technique and recovery"]),
                ("Recovery session", "Restore movement and prepare for tomorrow", "20 min", "figure.cooldown", ["Move at easy intensity", "Complete mobility work", "Plan sleep and hydration"])
            ])
        }
    }

    private static func content(_ values: [(String, String, String, String, [String])]) -> [TrainingContentItem] {
        values.map { TrainingContentItem(title: $0.0, detail: $0.1, duration: $0.2, icon: $0.3, steps: $0.4, videoURL: nil) }
    }

    private static func videoContent() -> [TrainingContentItem] {
        [
            TrainingContentItem(title: "Squat form", detail: "Stance, depth, bracing, and knee tracking", duration: "6 min video", icon: "figure.strengthtraining.traditional", steps: ["Set a stable stance", "Brace before descending", "Drive through the whole foot"], videoURL: URL(string: "https://www.youtube.com/results?search_query=squat+form+tutorial")),
            TrainingContentItem(title: "Running drills", detail: "Posture, cadence, and efficient foot strike", duration: "8 min video", icon: "figure.run", steps: ["Practice tall posture", "Use quick relaxed steps", "Add short controlled strides"], videoURL: URL(string: "https://www.youtube.com/results?search_query=running+form+drills")),
            TrainingContentItem(title: "Core stability", detail: "Bracing, anti-rotation, and trunk control", duration: "7 min video", icon: "figure.core.training", steps: ["Start with breathing and bracing", "Keep the pelvis controlled", "Stop before form changes"], videoURL: URL(string: "https://www.youtube.com/results?search_query=core+stability+training"))
        ]
    }
}

private struct TrainingActivityEntry: Identifiable {
    let id = UUID()
    let text: String
    let date = Date()
}

private struct TrainingFeatureHero: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let completedCount: Int
    let totalCount: Int
    
    private var progress: Double {
        guard totalCount > 0 else { return 0 }
        return Double(completedCount) / Double(totalCount)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .frame(width: 54, height: 54)
                    .background(color.gradient, in: RoundedRectangle(cornerRadius: 16))
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.title2.bold())
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text("Session progress")
                        .font(.caption.weight(.semibold))
                    Spacer()
                    Text("\(completedCount) of \(totalCount)")
                        .font(.caption)
                        .foregroundStyle(color)
                }
                
                ProgressView(value: progress)
                    .tint(color)
            }
        }
        .padding(18)
        .glassCard(cornerRadius: 22, tint: color)
    }
}

private struct TrainingFocusCard: View {
    let items: [String]
    @Binding var completedItems: Set<Int>
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Today's focus", systemImage: "checklist")
                .font(.headline)
                .foregroundStyle(color)
            
            ForEach(items.indices, id: \.self) { index in
                Button {
                    if completedItems.contains(index) {
                        completedItems.remove(index)
                    } else {
                        completedItems.insert(index)
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: completedItems.contains(index) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(completedItems.contains(index) ? color : .secondary)
                        
                        Text(items[index])
                            .foregroundStyle(.black)
                            .strikethrough(completedItems.contains(index))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 5)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(18)
        .glassCard(cornerRadius: 20, tint: color)
    }
}

private struct TrainingQuickLog: View {
    @Binding var text: String
    @Binding var entries: [TrainingActivityEntry]
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Quick log", systemImage: "square.and.pencil")
                .font(.headline)
                .foregroundStyle(color)
            
            HStack {
                TextField("Add a workout note or result", text: $text)
                    .textFieldStyle(.roundedBorder)
                    .submitLabel(.done)
                    .onSubmit(addEntry)
                
                Button(action: addEntry) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(color)
                }
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel("Add training log")
            }
            
            ForEach(entries) { entry in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(color)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.text)
                        Text(entry.date, format: .dateTime.hour().minute())
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.top, 4)
            }
        }
        .padding(18)
        .glassCard(cornerRadius: 20, tint: color)
    }
    
    private func addEntry() {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }
        entries.insert(TrainingActivityEntry(text: trimmedText), at: 0)
        text = ""
    }
}


private struct WorkoutVoiceNote: Identifiable {
    let url: URL
    let createdAt: Date
    var id: URL { url }
}

@MainActor
@Observable
private final class WorkoutVoiceNotes {
    private(set) var notes: [WorkoutVoiceNote] = []
    private(set) var isRecording = false
    private(set) var isPreparing = false
    private(set) var playingURL: URL?
    private(set) var recordingSeconds = 0
    var errorMessage: String?

    @ObservationIgnored private var recorder: AVAudioRecorder?
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var requestID = UUID()

    private var directory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("WorkoutVoiceNotes", isDirectory: true)
    }

    func load() {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            notes = try FileManager.default.contentsOfDirectory(
                at: directory, includingPropertiesForKeys: [.creationDateKey]
            )
            .filter { $0.pathExtension == "m4a" && $0 != recorder?.url }
            .map { url in
                WorkoutVoiceNote(url: url, createdAt: (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast)
            }
            .sorted { $0.createdAt > $1.createdAt }
        } catch {
            errorMessage = "Could not load your saved voice notes."
        }
    }

    func start() async {
        guard !isPreparing, !isRecording else { return }
        stopPlayback()
        errorMessage = nil
        let identifier = UUID()
        requestID = identifier
        isPreparing = true
        defer { if requestID == identifier { isPreparing = false } }
        let allowed = await AVAudioApplication.requestRecordPermission()
        guard requestID == identifier, !Task.isCancelled else { return }
        guard allowed else {
            errorMessage = "Allow microphone access in Settings to record a voice note."
            return
        }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
            let audio = try AVAudioRecorder(
                url: directory.appendingPathComponent(UUID().uuidString).appendingPathExtension("m4a"),
                settings: [
                    AVFormatIDKey: kAudioFormatMPEG4AAC,
                    AVSampleRateKey: 44100,
                    AVNumberOfChannelsKey: 1,
                    AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
                ]
            )
            recorder = audio
            guard audio.record() else {
                audio.deleteRecording()
                recorder = nil
                deactivateSession()
                errorMessage = "Could not start recording. Please try again."
                return
            }
            recordingSeconds = 0
            isRecording = true
        } catch {
            recorder = nil
            deactivateSession()
            errorMessage = "Could not access the microphone or save the recording."
        }
    }

    func saveRecording() {
        guard let recorder else { return }
        recorder.stop()
        self.recorder = nil
        isRecording = false
        deactivateSession()
        load()
    }

    func play(_ note: WorkoutVoiceNote) {
        guard !isRecording, !isPreparing else { return }
        if playingURL == note.url {
            stopPlayback()
            return
        }
        stopPlayback()
        errorMessage = nil
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            let audio = try AVAudioPlayer(contentsOf: note.url)
            guard audio.play() else {
                deactivateSession()
                errorMessage = "Could not play this voice note."
                return
            }
            player = audio
            playingURL = note.url
        } catch {
            deactivateSession()
            errorMessage = "Could not play this voice note."
        }
    }

    func delete(_ note: WorkoutVoiceNote) {
        if playingURL == note.url { stopPlayback() }
        do {
            try FileManager.default.removeItem(at: note.url)
            notes.removeAll { $0.id == note.id }
        } catch {
            errorMessage = "Could not delete this voice note."
        }
    }

    func refresh() {
        if let recorder {
            recordingSeconds = Int(recorder.currentTime)
            // An interruption can stop recording without a button tap.
            if !recorder.isRecording { saveRecording() }
        }
        if let player, !player.isPlaying { stopPlayback() }
    }

    func stop() {
        requestID = UUID()
        isPreparing = false
        saveRecording()
        stopPlayback()
    }

    private func stopPlayback() {
        guard player != nil else { return }
        player?.stop()
        player = nil
        playingURL = nil
        deactivateSession()
    }

    private func deactivateSession() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

private struct WorkoutVoiceNotesView: View {
    @State private var audio = WorkoutVoiceNotes()
    @State private var startTask: Task<Void, Never>?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Voice Notes", systemImage: "waveform")
                .font(.headline)

            Text("Record a workout reminder or how your session felt. Notes stay on this device.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                if audio.isRecording {
                    audio.saveRecording()
                } else {
                    startTask = Task { await audio.start() }
                }
            } label: {
                Label(audio.isRecording ? "Stop & Save Note" : "Record Voice Note",
                      systemImage: audio.isRecording ? "stop.circle.fill" : "mic.fill")
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .disabled(audio.isPreparing)

            if audio.isPreparing {
                ProgressView("Preparing microphone…")
            }
            if audio.isRecording {
                Text("Recording · \(audio.recordingSeconds) seconds")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            if let error = audio.errorMessage {
                Text(error).font(.caption).foregroundStyle(.secondary)
            }

            ForEach(audio.notes) { note in
                HStack(spacing: 12) {
                    Button {
                        audio.play(note)
                    } label: {
                        Image(systemName: audio.playingURL == note.url ? "stop.circle.fill" : "play.circle.fill")
                            .font(.title2)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel(audio.playingURL == note.url ? "Stop voice note" : "Play voice note")
                    .disabled(audio.isRecording || audio.isPreparing)

                    Text(note.createdAt, format: .dateTime.month().day().hour().minute())
                        .font(.subheadline)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Button(role: .destructive) {
                        audio.delete(note)
                    } label: {
                        Image(systemName: "trash")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel("Delete voice note")
                }
                .foregroundStyle(.black)
            }
        }
        .task {
            audio.load()
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(250)) }
                catch { break }
                audio.refresh()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                startTask?.cancel()
                audio.stop()
            }
        }
        .onDisappear {
            startTask?.cancel()
            audio.stop()
        }
    }
}

struct ThemedWorkoutTimerView: View {
    @State private var isRunning = false
    @State private var startedAt = Date()
    @State private var savedDuration: TimeInterval = 0
    
    var body: some View {
        ZStack {
            PaperBackground()
            
            ScrollView {
                VStack(spacing: 24) {
                    Image(systemName: "stopwatch.fill")
                        .font(.system(size: Theme.fontSize(42), weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 88, height: 88)
                        .background(Theme.primary.gradient, in: Circle())
                        .shadow(color: Theme.primary.opacity(0.3), radius: 12, y: 6)
                    
                    SwiftUI.TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text(duration(at: context.date), format: .time(pattern: .hourMinuteSecond))
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .frame(maxWidth: .infinity)
                            .contentTransition(.numericText())
                    }
                    
                    Text(isRunning ? "Workout in progress" : "Ready for your next workout")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    
                    VStack(spacing: 14) {
                        Button(action: toggleTimer) {
                            Label(isRunning ? "Pause" : "Start", systemImage: isRunning ? "pause.fill" : "play.fill")
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .foregroundStyle(.black)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(isRunning ? Theme.rose : Theme.secondary)
                        
                        Button {
                            isRunning = false
                            savedDuration = 0
                            startedAt = Date()
                        } label: {
                            Label("Reset", systemImage: "arrow.counterclockwise")
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .foregroundStyle(.black)
                        }
                        .buttonStyle(.bordered)
                    }

                    WorkoutVoiceNotesView()
                }
                .padding(24)
                .frame(maxWidth: .infinity)
                .glassCard(cornerRadius: 28, tint: Theme.primary)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
                .padding(16)
            }
        }
        .navigationTitle("Workout Timer")
        .navigationBarTitleDisplayMode(.inline)
        .appPageTheme()
    }
    
    private func duration(at date: Date) -> Duration {
        .seconds(savedDuration + (isRunning ? date.timeIntervalSince(startedAt) : 0))
    }
    
    private func toggleTimer() {
        if isRunning {
            savedDuration += Date().timeIntervalSince(startedAt)
        } else {
            startedAt = Date()
        }
        isRunning.toggle()
    }
}

#endif
