import SwiftUI
import Observation
import CoreMotion
import MapKit
import CoreLocation

private struct PerformanceGoal: Identifiable, Codable {
    var id = UUID()
    var title: String
    var target: Int
    var progress = 0
    var unit: String
}

private struct LoggedWorkoutSession: Identifiable, Codable {
    var id = UUID()
    var title: String
    var date: Date
    var minutes: Int
    var notes: String
}

private struct StrengthLevel: Identifiable, Codable {
    var id = UUID()
    var title: String
    var requirement: String
    var achieved = false
}

@MainActor
@Observable
private final class TrainingRecords {
    var goals: [PerformanceGoal] = []
    var sessions: [LoggedWorkoutSession] = []
    var levels: [StrengthLevel] = []
    var error: String?

    init() {
        do {
            let defaults = UserDefaults.standard
            if let data = defaults.data(forKey: "performanceGoals.v1") {
                goals = try JSONDecoder().decode([PerformanceGoal].self, from: data)
            }
            if let data = defaults.data(forKey: "workoutSessions.v1") {
                sessions = try JSONDecoder().decode([LoggedWorkoutSession].self, from: data)
            }
            if let data = defaults.data(forKey: "strengthLevels.v1") {
                levels = try JSONDecoder().decode([StrengthLevel].self, from: data)
            }
        } catch {
            self.error = "Some saved training records could not be loaded."
        }
    }

    func saveGoals() { save(goals, key: "performanceGoals.v1") }
    func saveSessions() { save(sessions, key: "workoutSessions.v1") }
    func saveLevels() { save(levels, key: "strengthLevels.v1") }

    private func save<T: Encodable>(_ value: T, key: String) {
        do {
            UserDefaults.standard.set(try JSONEncoder().encode(value), forKey: key)
        } catch {
            self.error = "Your changes could not be saved."
        }
    }
}

struct PerformanceGoalsScreen: View {
    @State private var records = TrainingRecords()
    @State private var title = ""
    @State private var unit = "sessions"
    @State private var target = 10

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                PerformanceTrackingHeader(goalCount: records.goals.count)
                PerformanceGoalComposer(title: $title, unit: $unit, target: $target) {
                    records.goals.append(PerformanceGoal(title: title.trimmingCharacters(in: .whitespacesAndNewlines), target: target, unit: unit.trimmingCharacters(in: .whitespacesAndNewlines)))
                    records.saveGoals()
                    title = ""
                }

                if records.goals.isEmpty {
                    ContentUnavailableView("No goals yet", systemImage: "target", description: Text("Add a performance goal to begin tracking progress."))
                        .frame(maxWidth: .infinity, minHeight: 220)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24))
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 280), spacing: 16)], spacing: 16) {
                        ForEach($records.goals) { $goal in
                            PerformanceGoalRow(goal: $goal) {
                                records.goals.removeAll { $0.id == goal.id }
                                records.saveGoals()
                            }
                        }
                    }
                }

                if let error = records.error {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                }
            }
            .frame(maxWidth: 900)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .onChange(of: records.goals.map(\.progress)) { _, _ in records.saveGoals() }
        .navigationTitle("Performance Tracking")
        .appPageTheme()
    }
}

private struct PerformanceGoalRow: View {
    @Binding var goal: PerformanceGoal
    let delete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(goal.title, systemImage: goal.progress >= goal.target ? "checkmark.circle.fill" : "target")
                .font(.headline)
            ProgressView(value: Double(goal.progress), total: Double(goal.target))
            Stepper("\(goal.progress) / \(goal.target) \(goal.unit)", value: $goal.progress, in: 0...goal.target)
            if goal.progress == goal.target {
                Label("Goal achieved", systemImage: "trophy.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.green)
            }
            Button("Delete Goal", systemImage: "trash", role: .destructive, action: delete)
                .font(.caption.weight(.semibold))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }
}

private struct PerformanceTrackingHeader: View {
    let goalCount: Int

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.title)
                .foregroundStyle(.white)
                .frame(width: 58, height: 58)
                .background(.orange.gradient, in: RoundedRectangle(cornerRadius: 18))
            VStack(alignment: .leading, spacing: 4) {
                Text("Build measurable progress")
                    .font(.title2.bold())
                Text("\(goalCount) active \(goalCount == 1 ? "goal" : "goals")")
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24))
    }
}

private struct PerformanceGoalComposer: View {
    @Binding var title: String
    @Binding var unit: String
    @Binding var target: Int
    let add: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Add a goal").font(.headline)
            TextField("Goal name", text: $title)
                .textFieldStyle(.roundedBorder)
            HStack(spacing: 12) {
                TextField("Unit, e.g. km", text: $unit)
                    .textFieldStyle(.roundedBorder)
                TextField("Target", value: $target, format: .number)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 150)
            }
            Button("Add Goal", systemImage: "plus", action: add)
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || unit.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || target < 1 || target > 100000)
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24))
    }
}

struct WorkoutSessionsScreen: View {
    @State private var records = TrainingRecords()
    @State private var adding = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                WorkoutLoggerHeader(
                    sessionCount: records.sessions.count,
                    totalMinutes: records.sessions.reduce(0) { $0 + $1.minutes },
                    add: { adding = true }
                )

                if records.sessions.isEmpty {
                    ContentUnavailableView("No sessions yet", systemImage: "dumbbell", description: Text("Tap Add Session to log your first workout."))
                        .frame(maxWidth: .infinity, minHeight: 280)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24))
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 270), spacing: 16)], spacing: 16) {
                        ForEach(records.sessions) { session in
                            WorkoutSessionCard(session: session) {
                                records.sessions.removeAll { $0.id == session.id }
                                records.saveSessions()
                            }
                        }
                    }
                }

                if let error = records.error {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                }
            }
            .frame(maxWidth: 900)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .navigationTitle("Workout Logger")
        .toolbar {
            Button("Add Session", systemImage: "plus") { adding = true }
                .foregroundStyle(.black)
        }
        .sheet(isPresented: $adding) {
            WorkoutSessionEditor { session in
                records.sessions.append(session)
                records.sessions.sort { $0.date > $1.date }
                records.saveSessions()
            }
        }
        .appPageTheme()
    }
}

private struct WorkoutLoggerHeader: View {
    let sessionCount: Int
    let totalMinutes: Int
    let add: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your workout history").font(.title2.bold())
                    Text("Log each session and keep your training consistent.")
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 12)
                Button("Add Session", systemImage: "plus", action: add)
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
            }
            HStack(spacing: 12) {
                Label("\(sessionCount) sessions", systemImage: "figure.run")
                Spacer()
                Label("\(totalMinutes) minutes", systemImage: "clock.fill")
            }
            .font(.subheadline.weight(.semibold))
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24))
    }
}

private struct WorkoutSessionCard: View {
    let session: LoggedWorkoutSession
    let delete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Image(systemName: "dumbbell.fill")
                    .foregroundStyle(.orange)
                Text(session.title).font(.headline)
                Spacer()
                Button("Delete", systemImage: "trash", role: .destructive, action: delete)
                    .labelStyle(.iconOnly)
            }
            Text(session.date, format: .dateTime.month().day().year().hour().minute())
                .font(.caption).foregroundStyle(.secondary)
            Label("\(session.minutes) minutes", systemImage: "clock")
                .font(.subheadline.weight(.semibold))
            if !session.notes.isEmpty {
                Text(session.notes)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(4)
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }
}

private struct WorkoutSessionEditor: View {
    let save: (LoggedWorkoutSession) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var date = Date()
    @State private var minutes = 30
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Session name", text: $title)
                DatePicker("Date", selection: $date, in: ...Date())
                Stepper("Duration: \(minutes) minutes", value: $minutes, in: 1...1440)
                TextField("Exercises, sets, reps, and notes", text: $notes, axis: .vertical)
                    .lineLimit(3...8)
            }
            .navigationTitle("Add Session")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.foregroundStyle(.black)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save(LoggedWorkoutSession(title: title.trimmingCharacters(in: .whitespacesAndNewlines), date: date, minutes: minutes, notes: notes))
                        dismiss()
                    }
                    .foregroundStyle(.black)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

struct StrengthLevelsScreen: View {
    @State private var records = TrainingRecords()
    @State private var title = ""
    @State private var requirement = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                StrengthProgressHeader(
                    achieved: records.levels.filter(\.achieved).count,
                    total: records.levels.count
                )
                StrengthLevelComposer(title: $title, requirement: $requirement) {
                    records.levels.append(StrengthLevel(title: title.trimmingCharacters(in: .whitespacesAndNewlines), requirement: requirement.trimmingCharacters(in: .whitespacesAndNewlines)))
                    records.saveLevels()
                    title = ""
                    requirement = ""
                }

                if records.levels.isEmpty {
                    ContentUnavailableView("No strength levels", systemImage: "dumbbell.fill", description: Text("Create a level and mark it complete when you reach the target."))
                        .frame(maxWidth: .infinity, minHeight: 240)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24))
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 280), spacing: 16)], spacing: 16) {
                        ForEach($records.levels) { $level in
                            StrengthLevelCard(level: $level) {
                                records.levels.removeAll { $0.id == level.id }
                                records.saveLevels()
                            }
                        }
                    }
                }

                if let error = records.error {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                }
            }
            .frame(maxWidth: 900)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .onChange(of: records.levels.map(\.achieved)) { _, _ in records.saveLevels() }
        .navigationTitle("Strength Progress")
        .appPageTheme()
    }
}

private struct StrengthProgressHeader: View {
    let achieved: Int
    let total: Int

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "dumbbell.fill")
                .font(.title)
                .foregroundStyle(.white)
                .frame(width: 58, height: 58)
                .background(.purple.gradient, in: RoundedRectangle(cornerRadius: 18))
            VStack(alignment: .leading, spacing: 5) {
                Text("Build strength step by step")
                    .font(.title2.bold())
                Text("\(achieved) of \(total) levels achieved")
                    .foregroundStyle(.secondary)
                ProgressView(value: Double(achieved), total: Double(max(total, 1)))
                    .tint(.purple)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24))
    }
}

private struct StrengthLevelComposer: View {
    @Binding var title: String
    @Binding var requirement: String
    let add: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Add a strength level").font(.headline)
            TextField("Level name, e.g. Beginner", text: $title)
                .textFieldStyle(.roundedBorder)
            TextField("Target, e.g. squat 40 kg for 5 reps", text: $requirement, axis: .vertical)
                .lineLimit(2...4)
                .textFieldStyle(.roundedBorder)
            Button("Add Level", systemImage: "plus", action: add)
                .buttonStyle(.borderedProminent)
                .tint(.purple)
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || requirement.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24))
    }
}

private struct StrengthLevelCard: View {
    @Binding var level: StrengthLevel
    let delete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: level.achieved ? "checkmark.seal.fill" : "figure.strengthtraining.traditional")
                    .foregroundStyle(level.achieved ? .green : .purple)
                Text(level.title).font(.headline)
                Spacer()
                Button("Delete", systemImage: "trash", role: .destructive, action: delete)
                    .labelStyle(.iconOnly)
            }
            Text(level.requirement)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Toggle(level.achieved ? "Achieved" : "In progress", isOn: $level.achieved)
                .font(.subheadline.weight(.semibold))
                .tint(.green)
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }
}

@MainActor
@Observable
private final class DailySteps {
    var count: Int?
    var status = "Enable step counting to read today's steps from this iPhone."
    @ObservationIgnored private let pedometer = CMPedometer()
    @ObservationIgnored private var generation = UUID()
    @ObservationIgnored private var day = Date.distantPast

    func start() {
        stop()
        guard CMPedometer.isStepCountingAvailable() else {
            status = "Step counting is unavailable on this device. Try a physical iPhone."
            return
        }
        guard CMPedometer.authorizationStatus() != .denied,
              CMPedometer.authorizationStatus() != .restricted else {
            status = "Allow Motion & Fitness access in Settings to see your steps."
            return
        }
        day = Calendar.current.startOfDay(for: Date())
        count = nil
        status = "Loading today's steps…"
        let token = generation
        pedometer.queryPedometerData(from: day, to: Date()) { [weak self] data, error in
            let steps = data?.numberOfSteps.intValue
            let failed = error != nil
            Task { @MainActor [weak self] in
                guard let self, self.generation == token else { return }
                // A live update may have arrived while the historical query was running.
                if self.count == nil { self.receive(steps, failed: failed) }
            }
        }
        pedometer.startUpdates(from: day) { [weak self] data, error in
            let steps = data?.numberOfSteps.intValue
            let failed = error != nil
            Task { @MainActor [weak self] in
                guard let self, self.generation == token else { return }
                if !Calendar.current.isDateInToday(self.day) { self.start(); return }
                self.receive(steps, failed: failed)
            }
        }
    }

    private func receive(_ steps: Int?, failed: Bool) {
        if failed {
            status = "Could not read steps. Check Motion & Fitness permission in Settings and try again."
        } else if let steps {
            count = steps
            status = "Today's steps recorded by this iPhone."
        }
    }

    func stop() {
        generation = UUID()
        pedometer.stopUpdates()
    }
}

struct LiveStepsScreen: View {
    @State private var steps = DailySteps()
    @AppStorage("stepsCounter.enabled") private var enabled = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                StepsHeroCard(count: steps.count, target: 10_000)
                StepsStatusCard(status: steps.status, enabled: enabled) {
                    enabled = true
                    steps.start()
                }
                StepsTipGrid()
            }
            .frame(maxWidth: 760)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .navigationTitle("Steps Counter")
        .onAppear { if enabled { steps.start() } }
        .onDisappear { steps.stop() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active && enabled { steps.start() }
            else if phase == .background { steps.stop() }
        }
        .appPageTheme()
    }
}

private struct StepsHeroCard: View {
    let count: Int?
    let target: Int

    var body: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .stroke(.orange.opacity(0.18), lineWidth: 16)
                Circle()
                    .trim(from: 0, to: min(Double(count ?? 0) / Double(target), 1))
                    .stroke(.orange.gradient, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 3) {
                    Image(systemName: "figure.walk")
                        .font(.title2)
                        .foregroundStyle(.orange)
                    Text(count.map { $0.formatted() } ?? "—")
                        .font(.largeTitle.bold())
                        .monospacedDigit()
                    Text("steps today")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 190, height: 190)

            Text("Daily goal: \(target.formatted()) steps")
                .font(.headline)
            ProgressView(value: Double(count ?? 0), total: Double(target))
                .tint(.orange)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28))
    }
}

private struct StepsStatusCard: View {
    let status: String
    let enabled: Bool
    let refresh: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Motion & Fitness", systemImage: "iphone.gen3.motion")
                .font(.headline)
            Text(status)
                .foregroundStyle(.secondary)
            Button(enabled ? "Refresh Steps" : "Enable Step Counting", systemImage: "arrow.clockwise", action: refresh)
                .buttonStyle(.borderedProminent)
                .tint(.orange)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24))
    }
}

private struct StepsTipGrid: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 16)], spacing: 16) {
            StepsTipCard(icon: "calendar", title: "Move throughout the day", detail: "A few short walks can make your goal easier to reach.")
            StepsTipCard(icon: "flame.fill", title: "Build consistency", detail: "Aim for a repeatable daily total before increasing your target.")
        }
    }
}

private struct StepsTipCard: View {
    let icon: String
    let title: LocalizedStringResource
    let detail: LocalizedStringResource

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.orange)
            Text(title).font(.headline)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 145, alignment: .topLeading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }
}

@MainActor
@Observable
private final class DistanceRoute: NSObject, CLLocationManagerDelegate {
    var coordinates: [CLLocationCoordinate2D] = []
    var meters = 0.0
    var isTracking = false
    var status = "Start a route to track your distance while this screen is open."
    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private var previous: CLLocation?
    @ObservationIgnored private var wantsTracking = false
    @ObservationIgnored private var startedAt = Date()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 5
        manager.activityType = .fitness
    }

    func start() {
        wantsTracking = true
        switch manager.authorizationStatus {
        case .notDetermined:
            status = "Waiting for location permission…"
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            coordinates = []
            meters = 0
            previous = nil
            startedAt = Date()
            isTracking = true
            status = "Finding your location…"
            manager.startUpdatingLocation()
        default:
            wantsTracking = false
            status = "Allow location access in Settings to record a route."
        }
    }

    func stop() {
        wantsTracking = false
        manager.stopUpdatingLocation()
        if isTracking { status = "Route stopped. Start a new route when you're ready." }
        isTracking = false
        previous = nil
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if wantsTracking { start() }
        if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted {
            stop()
            status = "Allow location access in Settings to record a route."
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard isTracking else { return }
        for location in locations {
            // Reject stale fixes and poor accuracy to reduce GPS distance spikes.
            guard location.timestamp >= startedAt, location.horizontalAccuracy >= 0,
                  location.horizontalAccuracy <= 30 else { continue }
            if let previous {
                guard location.timestamp > previous.timestamp else { continue }
                let distance = location.distance(from: previous)
                let seconds = location.timestamp.timeIntervalSince(previous.timestamp)
                guard distance >= 5, distance / seconds < 30 else { continue }
                meters += distance
            }
            previous = location
            coordinates.append(location.coordinate)
            status = "Recording route. Keep this screen open."
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if (error as? CLError)?.code == .locationUnknown {
            status = "Waiting for a stronger GPS signal…"
        } else {
            stop()
            status = "Location is unavailable. Check location access and try again."
        }
    }
}

struct DistanceMapScreen: View {
    @State private var route = DistanceRoute()
    @State private var camera: MapCameraPosition = .automatic
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 16) {
            Map(position: $camera) {
                if route.coordinates.count > 1 {
                    MapPolyline(coordinates: route.coordinates)
                        .stroke(.orange, lineWidth: 5)
                }
                if let first = route.coordinates.first {
                    Marker("Start", coordinate: first).tint(.green)
                }
                if let last = route.coordinates.last {
                    Marker("Current position", coordinate: last)
                }
            }
            .mapControls { MapCompass(); MapScaleView() }
            .frame(minHeight: 220)

            VStack(spacing: 12) {
                Text(Measurement(value: route.meters, unit: UnitLength.meters), format: .measurement(width: .abbreviated, usage: .road))
                    .font(.title.bold()).monospacedDigit()
                Text(route.status).font(.caption).multilineTextAlignment(.center)
                Button(route.isTracking ? "Stop Route" : "Start New Route") {
                    if route.isTracking { route.stop() }
                    else { route.start(); camera = .automatic }
                }
                .buttonStyle(.bordered)
                .foregroundStyle(.black)
            }
            .padding()
        }
        .navigationTitle("Distance Tracker")
        .onChange(of: route.coordinates.count) { _, _ in camera = .automatic }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { route.stop() }
        }
        .onDisappear { route.stop() }
        .appPageTheme()
    }
}
