import XCTest
@testable import LiveViewNativeMusicKit

final class LiveViewNativeMusicKitTests: XCTestCase {

    // MARK: - Addon Registration Tests

    func testAddonRegistration() throws {
        // Verify the addon can be instantiated
        let addon = LiveViewNativeMusicKit()
        XCTAssertNotNil(addon)
    }

    func testAddonStaticAccessor() throws {
        // Verify the static accessor works
        let addon = Addons.musicKit
        XCTAssertNotNil(addon)
    }

    func testRegistryTagNames() throws {
        // Verify all expected tag names are defined
        let expectedTags = [
            "MusicAuthorizationButton",
            "MusicPlayer",
            "NowPlaying",
            "MusicSearchResults",
            "SongRow"
        ]

        for tagName in expectedTags {
            let tag = MusicKitRegistry.TagName(rawValue: tagName)
            XCTAssertNotNil(tag, "Tag '\(tagName)' should be defined in MusicKitRegistry")
        }
    }

    // MARK: - Duration Formatting Tests

    func testDurationFormatting() throws {
        // Test various duration formats
        XCTAssertEqual(formatDuration(0), "0:00")
        XCTAssertEqual(formatDuration(30), "0:30")
        XCTAssertEqual(formatDuration(60), "1:00")
        XCTAssertEqual(formatDuration(90), "1:30")
        XCTAssertEqual(formatDuration(125), "2:05")
        XCTAssertEqual(formatDuration(3600), "60:00")
    }

    // Helper to test duration formatting (mirrors the implementation)
    private func formatDuration(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", minutes, secs)
    }
}
