import XCTest
@testable import IntermezzoKit

final class LightRobustnessTests: XCTestCase {
    // MARK: NaN in stored data

    func testANaNBandBecomesNeutralDaylight() {
        let curve = CustomLightCurve(hourly: [Double.nan] + Array(repeating: 3000, count: 23))
        XCTAssertEqual(curve.hourly[0], LightSettings.maxKelvin)
        XCTAssertEqual(curve.encoded.split(separator: ",").first, "6500")   // no trap in Int(NaN)
    }

    func testAStoredCurveWithNaNOrInfinityLoadsSafely() {
        let text = (["nan", "inf", "-inf"] + Array(repeating: "4000", count: 21)).joined(separator: ",")
        let curve = CustomLightCurve.decode(text)
        XCTAssertNotNil(curve)
        XCTAssertTrue(curve?.hourly.allSatisfy(\.isFinite) == true)
        XCTAssertEqual(curve?.hourly[0], LightSettings.maxKelvin)
    }

    func testGammaGainsAreNeutralForANaNTemperature() {
        let m = ColorTemperature.multipliers(kelvin: .nan)
        XCTAssertEqual(m.r, 1); XCTAssertEqual(m.g, 1); XCTAssertEqual(m.b, 1)
    }

    // MARK: Gamma ownership while Light is off

    func testGammaIsLeftAloneWhenLightNeverTinted() {
        XCTAssertEqual(GammaOwnership.action(lightActive: false, weTinted: false), .leaveAlone)
    }

    func testGammaIsRestoredOnceWhenLightStops() {
        XCTAssertEqual(GammaOwnership.action(lightActive: false, weTinted: true), .restoreOnce)
        XCTAssertEqual(GammaOwnership.action(lightActive: true, weTinted: false), .apply)
        XCTAssertEqual(GammaOwnership.action(lightActive: true, weTinted: true), .apply)
    }

    // MARK: BetterDisplay device list

    func testTheDeviceListIsRefreshedWhenTheScreensChanged() {
        XCTAssertTrue(DisplaySetPolicy.needsRefresh(known: [], active: [1]))
        XCTAssertTrue(DisplaySetPolicy.needsRefresh(known: [1], active: [1, 2]), "a monitor plugged in")
        XCTAssertTrue(DisplaySetPolicy.needsRefresh(known: [1, 2], active: [1]), "a monitor unplugged")
        XCTAssertFalse(DisplaySetPolicy.needsRefresh(known: [2, 1], active: [1, 2]))
    }
}
