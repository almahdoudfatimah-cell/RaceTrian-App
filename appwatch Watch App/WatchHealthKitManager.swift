import HealthKit
import Observation

@MainActor
@Observable
final class WatchHealthKitManager {
    static let shared = WatchHealthKitManager()

    private let healthStore = HKHealthStore()
    private let authorizationKey = "watchHealthKitAuthorizationRequested"

    private(set) var isAvailable = HKHealthStore.isHealthDataAvailable()
    private(set) var hasRequestedAuthorization: Bool
    private(set) var isRequestingAuthorization = false
    private(set) var errorMessage: String?

    var statusText: String {
        if !isAvailable {
            return "Unavailable"
        }
        if isRequestingAuthorization {
            return "Connecting…"
        }
        if errorMessage != nil {
            return "Try again"
        }
        return hasRequestedAuthorization ? "Connected" : "Not connected"
    }

    private init() {
        hasRequestedAuthorization = UserDefaults.standard.bool(forKey: authorizationKey)
    }

    func requestAuthorization() async {
        guard isAvailable else {
            errorMessage = "Health data is not available on this Apple Watch."
            return
        }

        isRequestingAuthorization = true
        errorMessage = nil
        defer { isRequestingAuthorization = false }

        do {
            try await healthStore.requestAuthorization(toShare: [], read: healthTypes)
            hasRequestedAuthorization = true
            UserDefaults.standard.set(true, forKey: authorizationKey)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private var healthTypes: Set<HKObjectType> {
        var types: Set<HKObjectType> = [HKObjectType.workoutType()]

        [
            HKQuantityTypeIdentifier.stepCount,
            .heartRate,
            .activeEnergyBurned,
            .distanceWalkingRunning
        ].compactMap(HKQuantityType.quantityType(forIdentifier:))
            .forEach { types.insert($0) }

        return types
    }
}
