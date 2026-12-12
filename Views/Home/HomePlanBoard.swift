import SwiftUI

private enum HomePlanDestination: String, CaseIterable, Identifiable {
    case weekly
    case monthly
    case weekend
    case vacation
    case travel
    case training
    case achievement
    case raceVision
    
    var id: String { rawValue }
    
    var title: LocalizedStringResource {
        switch self {
        case .weekly: "Weekly Plan"
        case .monthly: "Monthly Plan"
        case .weekend: "Weekend Plan"
        case .vacation: "Vacation Plan"
        case .travel: "Travel Plan"
        case .training: "Train & Track"
        case .achievement: "Achievement Timer"
        case .raceVision: "Year Race Vision"
        }
    }
    
    var subtitle: LocalizedStringResource {
        switch self {
        case .weekly: "Build the next 7 days"
        case .monthly: "Set this month's focus"
        case .weekend: "Plan rest and activity"
        case .vacation: "Keep holidays organized"
        case .travel: "Prepare trips and workouts"
        case .training: "All sports and tracking"
        case .achievement: "Time your goal sessions"
        case .raceVision: "Map the racing year"
        }
    }
    
    var icon: String {
        switch self {
        case .weekly: "calendar.badge.clock"
        case .monthly: "calendar"
        case .weekend: "sun.max.fill"
        case .vacation: "beach.umbrella.fill"
        case .travel: "airplane"
        case .training: "figure.run"
        case .achievement: "stopwatch.fill"
        case .raceVision: "flag.checkered"
        }
    }
    
    var color: Color {
        switch self {
        case .weekly: Theme.primary
        case .monthly: .blue
        case .weekend: Theme.accent
        case .vacation: .cyan
        case .travel: .indigo
        case .training: Theme.secondary
        case .achievement: .purple
        case .raceVision: Theme.rose
        }
    }
    
    var chartPeriod: ScheduleTrackingPeriod {
        switch self {
        case .monthly: .month
        case .raceVision: .year
        default: .week
        }
    }

    var chatbotPrompt: String {
        switch self {
        case .weekly:
            String(localized: "Help me create a realistic plan. Ask about my priorities, available time, training, rest, and important deadlines, then build a schedule for the selected dates.")
        case .monthly:
            String(localized: "Help me create a monthly plan. Ask about my main goals, milestones, habits, training schedule, and recovery days, then organize them week by week.")
        case .weekend:
            String(localized: "Help me plan my weekend. Balance training, recovery, personal tasks, family time, and something enjoyable. Ask me questions before creating the plan.")
        case .vacation:
            String(localized: "Help me create a vacation plan with dates, activities, rest, fitness, packing, reservations, and a simple daily schedule. Ask for the missing details first.")
        case .travel:
            String(localized: "Help me create a travel plan. Ask about destination, dates, budget, transport, accommodation, activities, packing, and how I want to keep training while traveling.")
        case .training:
            String(localized: "Be my sports training planner. Ask which sports I practice, my level, goals, available days, equipment, injuries, and event dates. Create a training plan and tell me which metrics to track for every selected sport.")
        case .achievement:
            String(localized: "Help me build an achievement plan using timed focus sessions. Ask about the achievement, deadline, available time, and milestones. Then create tasks with a recommended timer duration for each session.")
        case .raceVision:
            String(localized: "Help me create my race vision for this year. Ask about my target races, dates, distances, current fitness, personal records, and dream achievement. Then build a month-by-month roadmap.")
        }
    }
}

struct HomePlanBoard: View {
    private let destinations = HomePlanDestination.allCases
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: horizontalSizeClass == .regular ? 200 : 140), spacing: 12)]
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("AI Board")
                        .font(.title3.bold())
                        .foregroundStyle(.primary)
                    Text("Add activities with start and finish times")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "rectangle.grid.2x2.fill")
                    .foregroundStyle(Theme.primary)
                    .accessibilityHidden(true)
            }
            
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(destinations) { destination in
                    NavigationLink {
                        planDestination(destination)
                    } label: {
                        HomePlanButton(
                            title: destination.title,
                            subtitle: destination.subtitle,
                            icon: destination.icon,
                            color: destination.color
                        )
                    }
                    .buttonStyle(PressScaleButtonStyle())
                }


            }
        }
        .padding(16)
        .glassCard(cornerRadius: 22, tint: Theme.primary)
    }
    
    @ViewBuilder
    private func planDestination(_ destination: HomePlanDestination) -> some View {
        if [.weekly, .monthly, .weekend, .vacation, .travel, .training, .achievement].contains(destination) {
            PlanChatbotView(
                title: destination.title,
                starterPrompt: destination.chatbotPrompt,
                icon: destination.icon,
                color: destination.color,
                showsTimer: destination == .achievement,
                category: destination.rawValue
            )
        } else if destination == .raceVision {
            RaceVisionMonthlyBoard()
        } else {
            LocalScheduleView(
                title: destination.title,
                storageKey: "localSchedule.\(destination.rawValue)",
                category: destination.rawValue,
                color: destination.color
            )
        }
    }
}

struct BoardScheduleTools: View {
    enum Mode {
        case charts, tracking, voice

        var title: LocalizedStringResource {
            switch self {
            case .charts: "Charts"
            case .tracking: "Tracking"
            case .voice: "Voice Schedule"
            }
        }
    }

    let mode: Mode

    var body: some View {
        List(HomePlanDestination.allCases) { destination in
            NavigationLink {
                if mode == .charts {
                    BoardScheduleChart(destination: destination)
                } else {
                    LocalScheduleView(
                        title: destination.title,
                        storageKey: "localSchedule.\(destination.rawValue)",
                        category: destination.rawValue,
                        color: destination.color,
                        opensActivityEditor: mode == .voice
                    )
                }
            } label: {
                Label {
                    Text(destination.title)
                } icon: {
                    Image(systemName: destination.icon)
                        .foregroundStyle(destination.color)
                }
                .padding(.vertical, 6)
            }
            .listRowBackground(Theme.surface)
        }
        .navigationTitle(mode.title)
        .appPageTheme()
    }
}

private struct BoardScheduleChart: View {
    let destination: HomePlanDestination
    @AppStorage private var savedSchedule: Data

    init(destination: HomePlanDestination) {
        self.destination = destination
        _savedSchedule = AppStorage(wrappedValue: Data(), "localSchedule.\(destination.rawValue)")
    }

    var body: some View {
        ScrollView {
            ScheduleTrackingView(
                activities: (try? JSONDecoder().decode([LocalScheduleActivity].self, from: savedSchedule)) ?? [],
                color: destination.color,
                initialPeriod: destination.chartPeriod
            )
            .padding()
        }
        .navigationTitle(destination.title)
        .appPageTheme()
    }
}

struct HomeScheduleSection: View {
    @AppStorage("homeScheduleCategory") private var category = ""

    var body: some View {
        if let destination = HomePlanDestination(rawValue: category) {
            HomeGeneratedSchedule(destination: destination)
                .id(destination.id)
        }
    }
}

private struct HomeGeneratedSchedule: View {
    let destination: HomePlanDestination
    @AppStorage private var savedSchedule: Data

    init(destination: HomePlanDestination) {
        self.destination = destination
        _savedSchedule = AppStorage(wrappedValue: Data(), "localSchedule.\(destination.rawValue)")
    }

    private var activities: [LocalScheduleActivity] {
        (try? JSONDecoder().decode([LocalScheduleActivity].self, from: savedSchedule)) ?? []
    }

    var body: some View {
        if !activities.isEmpty {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Label {
                        Text(destination.title)
                    } icon: {
                        Image(systemName: destination.icon)
                            .foregroundStyle(destination.color)
                    }
                    .font(.headline)
                    Spacer()
                    NavigationLink {
                        LocalScheduleView(
                            title: destination.title,
                            storageKey: "localSchedule.\(destination.rawValue)",
                            category: destination.rawValue,
                            color: destination.color
                        )
                    } label: {
                        Text("Edit")
                    }
                }

                ScheduleTrackingView(activities: activities, color: destination.color)

                Grid(alignment: .topLeading, horizontalSpacing: 16, verticalSpacing: 12) {
                    GridRow {
                        Text("Time")
                        Text("Activity")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .font(.headline)
                    Divider().gridCellUnsizedAxes(.horizontal)

                    ForEach(activities) { item in
                        GridRow(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.start, format: .dateTime.month(.abbreviated).day())
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(item.start, style: .time)
                                Text("to")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                if !Calendar.current.isDate(item.start, inSameDayAs: item.finish) {
                                    Text(item.finish, format: .dateTime.month(.abbreviated).day())
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Text(item.finish, style: .time)
                            }
                            .monospacedDigit()
                            .accessibilityElement(children: .combine)

                            VStack(alignment: .leading, spacing: 8) {
                                Button {
                                    var updated = activities
                                    if let index = updated.firstIndex(where: { $0.id == item.id }) {
                                        updated[index].completedAt = item.completedAt == nil ? Date() : nil
                                        if let data = try? JSONEncoder().encode(updated) {
                                            savedSchedule = data
                                        }
                                    }
                                } label: {
                                    Label(item.completedAt == nil ? "Mark complete" : "Completed",
                                          systemImage: item.completedAt == nil ? "circle" : "checkmark.circle.fill")
                                }
                                .font(.caption.weight(.semibold))
                                .buttonStyle(.borderless)
                                .accessibilityLabel("\(item.completedAt == nil ? "Mark complete" : "Mark incomplete"): \(item.activity)")
                                Text(item.activity)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        Divider().gridCellUnsizedAxes(.horizontal)
                    }
                }
                .font(.body)
            }
            .padding(16)
            .glassCard(cornerRadius: 22, tint: destination.color)
        }
    }
}

private struct HomePlanButton: View {
    let title: LocalizedStringResource
    let subtitle: LocalizedStringResource
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 11))
            
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.primary)
                .lineLimit(2, reservesSpace: true)
            
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
                .lineLimit(2, reservesSpace: true)
        }
        .frame(maxWidth: .infinity, minHeight: 126, alignment: .topLeading)
        .padding(14)
        .background(color.opacity(0.10), in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(color.opacity(0.22))
        }
    }
}

private struct PlanChatbotView: View {
    let title: LocalizedStringResource
    let starterPrompt: String
    let icon: String
    let color: Color
    let showsTimer: Bool
    let category: String
    
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @StateObject private var viewModel = CoachViewModel()
    @State private var inputText = ""
    @State private var scheduleFocus = ""
    @State private var scheduleStart = Date()
    @State private var scheduleLength: ScheduleLength = .week

    private enum ScheduleLength: String, CaseIterable, Identifiable {
        case day, week
        var id: String { rawValue }
    }
    @State private var showingScheduleSheet = false
    @State private var showingCalendar = false
    @State private var showingAddTask = false
    @State private var scheduleSaveError = false
    @FocusState private var inputFocused: Bool
    
    var body: some View {
        ZStack {
            PaperBackground()
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                PlanChatHeader(title: title, icon: icon, color: color)
                
                if showsTimer {
                    PlanChatTimer(color: color)
                }
                
                ScrollViewReader { proxy in
                    GeometryReader { geometry in
                        ScrollView {
                            VStack(spacing: 12) {
                            scheduleTimeControls
                            ForEach(viewModel.messages) { message in
                                MessageBubble(message: message)
                                    .id(message.id)
                            }
                            
                            if viewModel.isThinking {
                                HStack(spacing: 10) {
                                    ProgressView()
                                        .tint(color)
                                    Text("Building your plan…")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                }
                                .padding(14)
                                .glassCard(cornerRadius: 16, tint: color)
                                .id("thinking")
                            }
                            if let error = viewModel.errorBanner {
                                ErrorBanner(message: error) { viewModel.errorBanner = nil }
                                Button("Retry message") {
                                    Task { await viewModel.retry() }
                                }
                                .disabled(viewModel.isThinking)
                            }

                            if latestAssistantPlan != nil && !viewModel.isThinking {
                                Button {
                                    showingScheduleSheet = true
                                } label: {
                                    Label("Add This Plan to Schedule", systemImage: "calendar.badge.plus")
                                        .font(.system(size: Theme.fontSize(15), weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(color.gradient, in: RoundedRectangle(cornerRadius: 16))
                                }
                                .buttonStyle(.plain)
                                .padding(.horizontal)
                                .padding(.top, 8)
                            }

                            HStack(spacing: 10) {
                                TextField("Describe your schedule priority…", text: $inputText, axis: .vertical)
                                    .lineLimit(1...4)
                                    .focused($inputFocused)
                                    .font(.body)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 14)
                                    .frame(minHeight: 52, alignment: .leading)
                                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 18)
                                            .strokeBorder(color.opacity(0.25))
                                    }
                                    .foregroundStyle(.primary)

                                Button {
                                    sendInput()
                                } label: {
                                    Image(systemName: "arrow.up")
                                        .font(.headline.bold())
                                        .foregroundStyle(.white)
                                        .frame(width: 44, height: 44)
                                        .background(color.gradient, in: Circle())
                                }
                                .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isThinking)
                                .accessibilityLabel("Send message")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding(.horizontal, 24)
                            .padding(.vertical, 20)
                            .frame(maxWidth: .infinity, minHeight: geometry.size.height, alignment: .center)
                        }
                    }
                    .onChange(of: viewModel.messages.count) { _, _ in
                        scrollToBottom(proxy)
                    }
                    .onChange(of: viewModel.isThinking) { _, _ in
                        scrollToBottom(proxy)
                    }
                }


            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Calendar", systemImage: "calendar") { showingCalendar = true }
            }
        }
        .sheet(isPresented: $showingCalendar) {
            PlanView()
        }
        .sheet(isPresented: $showingAddTask) {
            AddTaskSheet(
                tasks: Binding(
                    get: { WeekTaskStore.shared.tasks(for: scheduleStart) },
                    set: { WeekTaskStore.shared.saveTasks($0, for: scheduleStart) }
                ),
                date: scheduleStart
            )
            .presentationDetents([.large])
        }
        .alert("Schedule could not be saved", isPresented: $scheduleSaveError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Please try creating your schedule again.")
        }
        .sheet(isPresented: $showingScheduleSheet) {
            if let plan = latestAssistantPlan {
                AIPlanScheduleSheet(
                    planTitle: String(localized: title),
                    planText: plan,
                    startDate: scheduleStart
                )
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
        }
        .appPageTheme()
    }
    
    private var scheduleTimeControls: some View {
        VStack(alignment: .center, spacing: 12) {
            VStack(spacing: 8) {
                Text("Plan your schedule")
                    .font(.headline)
                NavigationLink("Saved activities") {
                    LocalScheduleView(
                        title: title,
                        storageKey: "localSchedule.\(category)",
                        category: category,
                        color: color
                    )
                }
                .font(.subheadline)
            }
            scheduleOptions
                .frame(maxWidth: 500)
            scheduleCalendar
                .frame(maxWidth: 500)
            Text(scheduleLength == .week ? "Your plan covers seven days from this date." : "Your plan covers the selected day.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { scheduleActionButtons }
                VStack(spacing: 12) { scheduleActionButtons }
            }
            .tint(color)
        }
        .frame(maxWidth: .infinity)
        .disabled(viewModel.isThinking)
        .padding()
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    private var scheduleCalendar: some View {
        DatePicker("Start date", selection: $scheduleStart, displayedComponents: .date)
            .datePickerStyle(.graphical)
            .tint(color)
            .scaleEffect(horizontalSizeClass == .regular ? 1.2 : 1)
            .padding(.vertical, horizontalSizeClass == .regular ? 36 : 0)
    }

    private var scheduleOptions: some View {
        HStack(spacing: 4) {
            scheduleLengthButton("Day", value: .day)
            scheduleLengthButton("Week", value: .week)
        }
        .padding(4)
        .background(color.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Schedule length")
    }

    private func scheduleLengthButton(_ title: LocalizedStringKey, value: ScheduleLength) -> some View {
        Button {
            scheduleLength = value
        } label: {
            Text(title)
                .font(.body.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background {
                    if scheduleLength == value {
                        RoundedRectangle(cornerRadius: 9).fill(color)
                    }
                }
                .foregroundStyle(scheduleLength == value ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(scheduleLength == value ? .isSelected : [])
    }

    @ViewBuilder
    private var scheduleActionButtons: some View {
        Button {
            let message = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !message.isEmpty {
                scheduleFocus = message
                inputText = ""
                inputFocused = false
            }
            createSchedule()
        } label: {
            Label("Create schedule", systemImage: "calendar.badge.plus")
                .frame(maxWidth: .infinity, minHeight: 36)
        }
        .buttonStyle(.borderedProminent)
        .disabled(viewModel.isThinking)

        Button {
            showingAddTask = true
        } label: {
            Label("Add task", systemImage: "plus")
                .frame(maxWidth: .infinity, minHeight: 36)
        }
        .buttonStyle(.bordered)
    }

    private var latestAssistantPlan: String? {
        viewModel.messages.last(where: {
            $0.role == .assistant && $0.content.contains("|")
        })?.content
    }

    private func createSchedule() {
        let calendar = Calendar.current
        let firstDay = calendar.startOfDay(for: scheduleStart)
        let dayCount = scheduleLength == .week ? 7 : 1
        var activities: [LocalScheduleActivity] = []
        for offset in 0..<dayCount {
            guard let day = calendar.date(byAdding: .day, value: offset, to: firstDay),
                  let start = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day),
                  let finish = calendar.date(bySettingHour: 17, minute: 0, second: 0, of: day) else { continue }
            activities += OfflineScheduleGenerator.activities(category: category, focus: scheduleFocus, start: start, finish: finish)
        }
        guard !activities.isEmpty else { return }

        let key = "localSchedule.\(category)"
        do {
            let existingData = UserDefaults.standard.data(forKey: key)
            let existing: [LocalScheduleActivity]
            if let existingData, !existingData.isEmpty {
                existing = try JSONDecoder().decode([LocalScheduleActivity].self, from: existingData)
            } else {
                existing = []
            }
            let data = try JSONEncoder().encode((existing + activities).sorted { $0.start < $1.start })
            UserDefaults.standard.set(data, forKey: key)
            UserDefaults.standard.set(category, forKey: "homeScheduleCategory")
            NotificationCenter.default.post(name: .watchSyncSourceDidChange, object: nil)
        } catch {
            scheduleSaveError = true
            return
        }

        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        let rows = activities.map { item in
            let description = item.activity.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "|", with: " ")
            return "| \(formatter.string(from: item.start)) | \(item.start.formatted(date: .omitted, time: .shortened))–\(item.finish.formatted(date: .omitted, time: .shortened)): \(description) |"
        }.joined(separator: "\n")
        let schedule = String(localized: "Here is a simple 9 AM–5 PM schedule. You can edit activities and times in Saved activities.") + "\n| Date | Activity |\n| --- | --- |\n" + rows
        viewModel.addBuiltInSchedule(request: scheduleFocus.isEmpty ? String(localized: "Create my schedule for the selected dates.") : scheduleFocus, schedule: schedule)
    }

    private func sendInput() {
        let message = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { return }
        scheduleFocus = message
        inputText = ""
        inputFocused = false
        createSchedule()
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.25)) {
            if viewModel.isThinking {
                proxy.scrollTo("thinking", anchor: .bottom)
            } else if let lastMessage = viewModel.messages.last {
                proxy.scrollTo(lastMessage.id, anchor: .bottom)
            }
        }
    }
}

private struct AIPlanScheduleItem: Identifiable {
    let id = UUID()
    var title: String
    var date: Date
    var isIncluded = true
}

private struct AIPlanScheduleSheet: View {
    let planTitle: String
    let planText: String

    @Environment(\.dismiss) private var dismiss
    @State private var items: [AIPlanScheduleItem]

    init(planTitle: String, planText: String, startDate: Date) {
        self.planTitle = planTitle
        self.planText = planText
        _items = State(initialValue: Self.extractScheduleItems(from: planText, startDate: startDate))
    }

    private var selectedCount: Int {
        items.filter(\.isIncluded).count
    }

    var body: some View {
        NavigationStack {
            ZStack {
                PaperBackground()

                List {
                    Section {
                        if items.isEmpty {
                            ContentUnavailableView(
                                "No schedule items found",
                                systemImage: "calendar.badge.exclamationmark",
                                description: Text("Ask the AI chatbot for a plan with clear daily steps, then try again.")
                            )
                        } else {
                            ForEach($items) { $item in
                                VStack(alignment: .leading, spacing: 8) {
                                    Toggle(isOn: $item.isIncluded) {
                                        Text(item.title)
                                            .font(.subheadline.weight(.semibold))
                                    }
                                    .tint(Theme.primary)
                                    DatePicker("Date", selection: $item.date, displayedComponents: .date)
                                        .disabled(!item.isIncluded)
                                }
                            }
                        }
                    } header: {
                        HStack {
                            Text("Review each date before adding")
                            Spacer()
                            Text("\(selectedCount) selected")
                        }
                    }

                    Section {
                        Button {
                            addToSchedule()
                        } label: {
                            Label("Send to Plan Calendar", systemImage: "calendar.badge.plus")
                                .font(.system(size: Theme.fontSize(16), weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(Theme.heroGradient, in: RoundedRectangle(cornerRadius: 15))
                        }
                        .buttonStyle(.plain)
                        .disabled(selectedCount == 0)
                        .listRowBackground(Color.clear)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle(planTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .appPageTheme()
    }

    private func addToSchedule() {
        for item in items where item.isIncluded {
            WeekTaskStore.shared.addTask(title: item.title, on: item.date)
        }

        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            NotificationCenter.default.post(name: .switchTab, object: 1)
        }
    }

    private static func extractScheduleItems(from text: String, startDate: Date) -> [AIPlanScheduleItem] {
        // Only activity rows belong in the schedule, not table headings or demo notices.
        let tableItems = text.components(separatedBy: .newlines).compactMap { line -> AIPlanScheduleItem? in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("|"), trimmed.hasSuffix("|") else { return nil }
            let cells = trimmed.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }
            guard cells.count == 2,
                  !cells[0].lowercased().contains("date"),
                  !cells[0].allSatisfy({ $0 == "-" || $0 == ":" || $0.isWhitespace }),
                  !cells[1].isEmpty else { return nil }
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.calendar = Calendar.current
            formatter.timeZone = .current
            formatter.dateFormat = "yyyy-MM-dd"
            formatter.isLenient = false
            if let date = formatter.date(from: cells[0]) {
                return AIPlanScheduleItem(title: cells[1], date: date)
            }
            return AIPlanScheduleItem(title: "\(cells[0]) — \(cells[1])", date: startDate)
        }
        if !tableItems.isEmpty { return tableItems }

        let ignoredPrefixes = ["here", "plan", "summary", "goal", "note", "tips"]
        let cleaned = text
            .components(separatedBy: .newlines)
            .map {
                $0.trimmingCharacters(in: .whitespacesAndNewlines)
                    .trimmingCharacters(in: CharacterSet(charactersIn: "-•*#0123456789. ):"))
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            }
            .filter { line in
                guard line.count >= 4, line.count <= 120 else { return false }
                let lower = line.lowercased()
                return !ignoredPrefixes.contains(where: { lower.hasPrefix($0 + ":") })
            }

        let unique = cleaned.reduce(into: [String]()) { result, item in
            if !result.contains(item) {
                result.append(item)
            }
        }

        let scheduleItems = Array(unique.prefix(14))
        return scheduleItems.map { AIPlanScheduleItem(title: $0, date: startDate) }
    }
}

private struct PlanChatHeader: View {
    let title: LocalizedStringResource
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3.bold())
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 14))
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("Simple schedule planner")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            HStack(spacing: 5) {
                Circle()
                    .fill(Theme.secondary)
                    .frame(width: 8, height: 8)
                Text("Chat")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
            }
        }
        .padding()
        .background(Theme.surface)
    }
}

private struct PlanChatTimer: View {
    let color: Color
    
    @State private var isRunning = false
    @State private var startedAt = Date()
    @State private var savedDuration: TimeInterval = 0
    
    var body: some View {
        HStack(spacing: 12) {
            SwiftUI.TimelineView(.periodic(from: .now, by: 1)) { context in
                Text(duration(at: context.date), format: .time(pattern: .hourMinuteSecond))
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
            }
            
            Spacer()
            
            Button(isRunning ? "Pause" : "Start") {
                toggle()
            }
            .buttonStyle(.borderedProminent)
            .tint(color)
            
            Button("Reset") {
                isRunning = false
                savedDuration = 0
                startedAt = Date()
            }
            .buttonStyle(.bordered)
            .tint(color)
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(color.opacity(0.10))
    }
    
    private func duration(at date: Date) -> Duration {
        .seconds(savedDuration + (isRunning ? date.timeIntervalSince(startedAt) : 0))
    }
    
    private func toggle() {
        if isRunning {
            savedDuration += Date().timeIntervalSince(startedAt)
        } else {
            startedAt = Date()
        }
        isRunning.toggle()
    }
}

private struct PersonalPlanItem: Identifiable {
    let id = UUID()
    let title: String
}

private struct PersonalPlanView: View {
    let title: LocalizedStringResource
    let prompt: LocalizedStringResource
    let icon: String
    let color: Color
    
    @State private var newItem = ""
    @State private var items: [PersonalPlanItem] = []
    
    var body: some View {
        List {
            Section {
                HStack(spacing: 12) {
                    TextField(prompt, text: $newItem)
                        .textInputAutocapitalization(.sentences)
                        .submitLabel(.done)
                        .onSubmit(addItem)
                    
                    Button(action: addItem) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(color)
                    }
                    .disabled(newItem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel("Add plan item")
                }
            } header: {
                Label("Add to plan", systemImage: icon)
            }
            
            Section("Plan Board") {
                if items.isEmpty {
                    ContentUnavailableView(
                        "Your plan is ready to build",
                        systemImage: "list.clipboard",
                        description: Text("Add your first item above.")
                    )
                } else {
                    ForEach(items) { item in
                        Label(item.title, systemImage: "circle")
                    }
                    .onDelete { offsets in
                        items.remove(atOffsets: offsets)
                    }
                }
            }
        }
        .navigationTitle(title)
        .appPageTheme()
    }
    
    private func addItem() {
        let trimmedItem = newItem.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedItem.isEmpty else { return }
        items.append(PersonalPlanItem(title: trimmedItem))
        newItem = ""
    }
}

private struct AchievementTimerView: View {
    @State private var isRunning = false
    @State private var sessionStart = Date()
    @State private var savedDuration: TimeInterval = 0
    @State private var achievement = ""
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                AchievementTimerHeader()
                
                TextField("Achievement you are working toward", text: $achievement)
                    .textFieldStyle(.roundedBorder)
                
                SwiftUI.TimelineView(.periodic(from: .now, by: 1)) { context in
                    Text(duration(at: context.date), format: .time(pattern: .hourMinuteSecond))
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(Theme.primary)
                        .contentTransition(.numericText())
                }
                
                HStack(spacing: 12) {
                    Button(isRunning ? "Pause" : "Start") {
                        toggleTimer()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(isRunning ? Theme.rose : Theme.secondary)
                    
                    Button("Reset", role: .destructive) {
                        isRunning = false
                        savedDuration = 0
                        sessionStart = Date()
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding()
        }
        .navigationTitle("Achievement Timer")
        .appPageTheme()
    }
    
    private func duration(at date: Date) -> Duration {
        .seconds(savedDuration + (isRunning ? date.timeIntervalSince(sessionStart) : 0))
    }
    
    private func toggleTimer() {
        if isRunning {
            savedDuration += Date().timeIntervalSince(sessionStart)
        } else {
            sessionStart = Date()
        }
        isRunning.toggle()
    }
}

private struct AchievementTimerHeader: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "trophy.fill")
                .font(.largeTitle)
                .foregroundStyle(.purple)
            Text("Focus on one achievement")
                .font(.title2.bold())
            Text("Start the timer when you begin working toward it.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }
}

private struct RaceVisionGoal: Identifiable {
    let id = UUID()
    let raceName: String
    let achievementGoal: String
    let raceDate: Date
    var isComplete = false
}

private struct RaceVisionYearView: View {
    @State private var raceName = ""
    @State private var achievementGoal = ""
    @State private var raceDate = Date()
    @State private var goals: [RaceVisionGoal] = []
    @State private var showingNewBoardConfirmation = false
    
    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]
    
    var body: some View {
        ZStack {
            PaperBackground()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    RaceVisionBoardHeader(
                        goalCount: goals.count,
                        createNewBoard: { showingNewBoardConfirmation = true }
                    )
                    
                    RaceVisionAddCard(
                        raceName: $raceName,
                        achievementGoal: $achievementGoal,
                        raceDate: $raceDate,
                        addGoal: addGoal
                    )
                    
                    Text("MY RACE VISION")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    
                    if goals.isEmpty {
                        RaceVisionEmptyBoard()
                    } else {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach($goals) { $goal in
                                RaceVisionGoalCard(goal: $goal) {
                                    goals.removeAll { $0.id == goal.id }
                                }
                            }
                        }
                    }
                }
                .padding()
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Year Race Vision")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "Create a new Race Vision Board?",
            isPresented: $showingNewBoardConfirmation,
            titleVisibility: .visible
        ) {
            Button("Create New Board", role: goals.isEmpty ? nil : .destructive) {
                goals.removeAll()
                raceName = ""
                achievementGoal = ""
                raceDate = Date()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if goals.isEmpty {
                Text("Your board is already empty and ready for new race goals.")
            } else {
                Text("This removes every race goal from the current board.")
            }
        }
        .appPageTheme()
    }
    
    private func addGoal() {
        let trimmedRaceName = raceName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedAchievement = achievementGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedRaceName.isEmpty else { return }
        
        goals.append(
            RaceVisionGoal(
                raceName: trimmedRaceName,
                achievementGoal: trimmedAchievement,
                raceDate: raceDate
            )
        )
        raceName = ""
        achievementGoal = ""
        raceDate = Date()
    }
}

private struct RaceVisionBoardHeader: View {
    let goalCount: Int
    let createNewBoard: () -> Void
    
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "flag.checkered")
                .font(.title.bold())
                .foregroundStyle(.white)
                .frame(width: 62, height: 62)
                .background(Theme.rose.gradient, in: RoundedRectangle(cornerRadius: 18))
            
            VStack(alignment: .leading, spacing: 4) {
                Text("My Race Vision Board")
                    .font(.title2.bold())
                    .foregroundStyle(.primary)
                Text("\(goalCount) race goals for this year")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Button(action: createNewBoard) {
                VStack(spacing: 4) {
                    Image(systemName: "plus.rectangle.on.rectangle")
                        .font(.title3.bold())
                    Text("New Board")
                        .font(.caption2.bold())
                }
                .foregroundStyle(.primary)
                .padding(10)
                .background(Theme.accent.opacity(0.45), in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(PressScaleButtonStyle())
            .accessibilityLabel("Create a new Race Vision Board")
        }
        .padding(18)
        .glassCard(cornerRadius: 22, tint: Theme.rose)
    }
}

private struct RaceVisionAddCard: View {
    @Binding var raceName: String
    @Binding var achievementGoal: String
    @Binding var raceDate: Date
    let addGoal: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Add a race dream", systemImage: "sparkles")
                .font(.headline)
                .foregroundStyle(.primary)
            
            TextField("Race name", text: $raceName)
                .textFieldStyle(.roundedBorder)
                .foregroundStyle(.primary)
            
            TextField("Achievement goal", text: $achievementGoal)
                .textFieldStyle(.roundedBorder)
                .foregroundStyle(.primary)
            
            DatePicker("Race date", selection: $raceDate, displayedComponents: .date)
                .foregroundStyle(.primary)
            
            Button(action: addGoal) {
                Label("Pin to Vision Board", systemImage: "pin.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(.white)
                    .padding(.vertical, 11)
                    .background(Theme.rose.gradient, in: RoundedRectangle(cornerRadius: 13))
            }
            .buttonStyle(.plain)
            .disabled(raceName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(18)
        .glassCard(cornerRadius: 22, tint: Theme.accent)
    }
}

private struct RaceVisionGoalCard: View {
    @Binding var goal: RaceVisionGoal
    let deleteGoal: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "pin.fill")
                    .foregroundStyle(Theme.rose)
                Spacer()
                Menu {
                    Button(goal.isComplete ? "Mark Active" : "Mark Achieved") {
                        goal.isComplete.toggle()
                    }
                    Button("Delete", role: .destructive, action: deleteGoal)
                } label: {
                    Image(systemName: "ellipsis.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
            
            Image(systemName: goal.isComplete ? "trophy.fill" : "flag.checkered")
                .font(.title)
                .foregroundStyle(goal.isComplete ? Theme.secondary : Theme.rose)
            
            Text(goal.raceName)
                .font(.headline)
                .foregroundStyle(.primary)
                .strikethrough(goal.isComplete)
                .lineLimit(2)
            
            if !goal.achievementGoal.isEmpty {
                Text(goal.achievementGoal)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
            
            Spacer(minLength: 0)
            
            Text(goal.raceDate, format: .dateTime.month(.abbreviated).day().year())
                .font(.caption2.bold())
                .foregroundStyle(.primary)
            
            Text(goal.isComplete ? "ACHIEVED" : "DREAM RACE")
                .font(.caption2.bold())
                .foregroundStyle(goal.isComplete ? Theme.secondary : Theme.rose)
        }
        .frame(maxWidth: .infinity, minHeight: 190, alignment: .topLeading)
        .padding(14)
        .background(
            LinearGradient(
                colors: [Theme.stickyPink, Theme.stickyPeach.opacity(0.78)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 18)
        )
        .rotationEffect(.degrees(goal.isComplete ? 0 : -1))
        .shadow(color: Theme.rose.opacity(0.18), radius: 8, y: 5)
    }
}

private struct RaceVisionMonthlyBoard: View {
    @AppStorage("raceVision.monthlyGoals") private var savedGoals = Data()
    @State private var year = Calendar.current.component(.year, from: Date())

    private var goals: [String: String] {
        (try? JSONDecoder().decode([String: String].self, from: savedGoals)) ?? [:]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Label("Your race roadmap", systemImage: "flag.checkered")
                    .font(.title2.bold())
                Text("Set one main goal for each month.")
                    .foregroundStyle(.secondary)

                Stepper(value: $year, in: 1900...2100) {
                    Text(year.formatted(.number.grouping(.never)))
                        .font(.headline)
                }

                ForEach(1...12, id: \.self) { month in
                    RaceVisionMonthCard(
                        date: Calendar.current.date(from: DateComponents(year: year, month: month, day: 1)) ?? Date(),
                        goal: goalBinding(month: month)
                    )
                }

                NavigationLink("Saved race activities") {
                    LocalScheduleView(
                        title: "Year Race Vision",
                        storageKey: "localSchedule.raceVision",
                        category: "raceVision",
                        color: Theme.rose
                    )
                }
            }
            .padding()
        }
        .background { PaperBackground() }
        .navigationTitle("Year Race Vision")
        .navigationBarTitleDisplayMode(.inline)
        .appPageTheme()
    }

    private func goalBinding(month: Int) -> Binding<String> {
        let key = "\(year)-\(month)"
        return Binding(
            get: { goals[key] ?? "" },
            set: { value in
                var updated = goals
                if value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    updated.removeValue(forKey: key)
                } else {
                    updated[key] = value
                }
                if let data = try? JSONEncoder().encode(updated) {
                    savedGoals = data
                }
            }
        )
    }
}

private struct RaceVisionMonthCard: View {
    let date: Date
    @Binding var goal: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(date, format: .dateTime.month(.wide))
                .font(.headline)
            TextField("Main goal", text: $goal, axis: .vertical)
                .lineLimit(2...4)
                .textFieldStyle(.roundedBorder)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .glassCard(cornerRadius: 18, tint: Theme.rose)
    }
}

private struct RaceVisionEmptyBoard: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "rectangle.grid.2x2.fill")
                .font(.largeTitle)
                .foregroundStyle(Theme.rose)
            Text("Your vision board is ready")
                .font(.headline)
                .foregroundStyle(.primary)
            Text("Add your first dream race and pin it here.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .glassCard(cornerRadius: 22, tint: Theme.rose)
    }
}
