import Foundation

#if canImport(RevenueCat)
@_spi(Experimental) import RevenueCat

enum RevenueCatAdTracking {
    static func trackAdLoaded(
        networkName: String?,
        mediatorName: MediatorName = .appLovin,
        adFormat: AdFormat = .rewarded,
        placement: String = "home_screen",
        adUnitID: String,
        impressionID: String
    ) {
        Purchases.shared.adTracker.trackAdLoaded(.init(
            networkName: networkName,
            mediatorName: mediatorName,
            adFormat: adFormat,
            placement: placement,
            adUnitId: adUnitID,
            impressionId: impressionID
        ))
    }

    static func trackAdRevenue(
        networkName: String?,
        mediatorName: MediatorName = .appLovin,
        adFormat: AdFormat = .rewarded,
        placement: String = "home_screen",
        adUnitID: String,
        impressionID: String,
        revenue: Double,
        currency: String,
        precision: AdRevenue.Precision = .exact
    ) {
        guard revenue.isFinite, revenue >= 0 else { return }

        let micros = min(revenue * 1_000_000, Double(Int.max))
        Purchases.shared.adTracker.trackAdRevenue(.init(
            networkName: networkName,
            mediatorName: mediatorName,
            adFormat: adFormat,
            placement: placement,
            adUnitId: adUnitID,
            impressionId: impressionID,
            revenueMicros: Int(micros.rounded()),
            currency: currency.uppercased(),
            precision: precision
        ))
    }
}
#endif
