import HealthKit
import Observation

@MainActor
@Observable
final class HealthKitManager {
    static let shared = HealthKitManager()

    private let healthStore = HKHealthStore()
    private let authorizationKey = "healthKitAuthorizationRequested"

    private(set) var isAvailable = HKHealthStore.isHealthDataAvailable()
    private(set) var hasRequestedAuthorization: Bool
    private(set) var isRequestingAuthorization = false
    private(set) var errorMessage: String?
    private(set) var permissionsAlreadyRequested = false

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
            errorMessage = "Health data is not available on this device."
            return
        }

        isRequestingAuthorization = true
        errorMessage = nil
        permissionsAlreadyRequested = false
        defer { isRequestingAuthorization = false }

        do {
            let status = try await healthStore.statusForAuthorizationRequest(toShare: [], read: healthTypes)
            if status == .unnecessary {
                permissionsAlreadyRequested = true
                return
            }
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
