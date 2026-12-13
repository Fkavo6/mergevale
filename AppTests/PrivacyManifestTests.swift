import XCTest
@testable import Mergevale

/// The privacy manifest inside the app (phase 4 spec section 5.1): no tracking, no data collected, and a reason for each
/// required reason API the game clock uses. These run in the app (hosted tests), so `Bundle.main` is the app.
final class PrivacyManifestTests: XCTestCase {
    private func manifest() throws -> [String: Any] {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"), "the manifest is bundled")
        let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil)
        return try XCTUnwrap(plist as? [String: Any])
    }

    private func reasons(for category: String) throws -> [String] {
        let types = try XCTUnwrap(manifest()["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
        let entry = try XCTUnwrap(types.first { $0["NSPrivacyAccessedAPIType"] as? String == category }, "\(category) is declared")
        return try XCTUnwrap(entry["NSPrivacyAccessedAPITypeReasons"] as? [String])
    }

    func testNothingIsTrackedOrCollected() throws {
        let m = try manifest()
        XCTAssertEqual(m["NSPrivacyTracking"] as? Bool, false)
        XCTAssertEqual((m["NSPrivacyTrackingDomains"] as? [String])?.count, 0)
        XCTAssertEqual((m["NSPrivacyCollectedDataTypes"] as? [Any])?.count, 0)
    }

    func testTheTimeSinceRestartHasItsReason() throws {
        XCTAssertEqual(try reasons(for: "NSPrivacyAccessedAPICategorySystemBootTime"), ["35F9.1"])
    }

    func testTheSettingsStoreHasItsReason() throws {
        XCTAssertEqual(try reasons(for: "NSPrivacyAccessedAPICategoryUserDefaults"), ["CA92.1"])
    }
}
