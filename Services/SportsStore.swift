import Foundation
import Combine

final class SportsStore: ObservableObject {
    static let shared = SportsStore()

    @Published var activities: [SportActivity] = []
    private let key = "sports.activities.v1"
    private var storageLoadFailed = false

    private init() { load() }

    // MARK: - CRUD

    func add(_ activity: SportActivity) {
        guard !storageLoadFailed else { return }
        activities.insert(activity, at: 0)
        save()
        NotificationCenter.default.post(name: .watchSyncSourceDidChange, object: nil)
    }

    func update(_ activity: SportActivity) {
        guard !storageLoadFailed else { return }
        guard let idx = activities.firstIndex(where: { $0.id == activity.id }) else { return }
        activities[idx] = activity
        save()
        NotificationCenter.default.post(name: .watchSyncSourceDidChange, object: nil)
    }

    func delete(_ activity: SportActivity) {
        guard !storageLoadFailed else { return }
        activities.removeAll { $0.id == activity.id }
        save()
        NotificationCenter.default.post(name: .watchSyncSourceDidChange, object: nil)
    }

    // MARK: - Stats

    var totalDistanceKm: Double { activities.reduce(0) { $0 + $1.distance } }
    var totalDurationMin: Int  { activities.reduce(0) { $0 + $1.duration } }
    var totalCalories: Int     { activities.reduce(0) { $0 + $1.calories } }

    func activitiesForType(_ type: SportType) -> [SportActivity] {
        activities.filter { $0.type == type }
    }

    func activitiesThisWeek() -> [SportActivity] {
        let start = Calendar.current.startOfWeek()
        return activities.filter { $0.date >= start }
    }

    // MARK: - Persistence

    private func storageURL() throws -> URL {
        var directory = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        ).appendingPathComponent("PrivateSportsStore", isDirectory: true)

        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )

        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)

        return directory.appendingPathComponent("sports.json")
    }

    private func save() {
        guard !storageLoadFailed else { return }

        do {
            var url = try storageURL()
            let data = try JSONEncoder().encode(activities)

            try data.write(
                to: url,
                options: [.atomic, .completeFileProtection]
            )

            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try url.setResourceValues(values)

            UserDefaults.standard.removeObject(forKey: key)
        } catch {
            print("Unable to save private sports records.")
        }
    }

    private func load() {
        do {
            let url = try storageURL()

            if FileManager.default.fileExists(atPath: url.path) {
                activities = try JSONDecoder().decode(
                    [SportActivity].self,
                    from: Data(contentsOf: url)
                )
                return
            }

            if let data = UserDefaults.standard.data(forKey: key) {
                activities = try JSONDecoder().decode(
                    [SportActivity].self,
                    from: data
                )
                save()
            }
        } catch {
            storageLoadFailed = true
            print("Unable to load private sports records.")
        }
    }
}

// MARK: - Calendar helper

private extension Calendar {
    func startOfWeek() -> Date {
        let comps = dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())
        return date(from: comps) ?? Date()
    }
}
