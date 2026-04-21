import Foundation
import XCTest
@testable import Studi0Clean

final class Studi0CleanTests: XCTestCase {
    func testScreenshotMatcherAcceptsMacScreenshotNames() {
        XCTAssertTrue(ScreenshotNameMatcher.matches("Screenshot 2026-04-20 at 10.27.38 AM.png"))
        XCTAssertTrue(ScreenshotNameMatcher.matches("Screenshot 2026-04-20 at 10.27.38\u{202F}AM.png"))
        XCTAssertTrue(ScreenshotNameMatcher.matches("Screenshot 2026-04-20 at 10.27.38\u{202F}AM (2).png"))
    }

    func testScreenshotMatcherRejectsNonScreenshotNames() {
        XCTAssertFalse(ScreenshotNameMatcher.matches("AI.png"))
        XCTAssertFalse(ScreenshotNameMatcher.matches("Menu Item Changes.png"))
        XCTAssertFalse(ScreenshotNameMatcher.matches("Screenshot 2026-04-20 at 10.27.38 AM.pdf"))
        XCTAssertFalse(ScreenshotNameMatcher.matches("Screenshot-not-really.png"))
    }

    func testArchiveFolderNameUsesIsoDate() {
        var components = DateComponents()
        components.year = 2026
        components.month = 4
        components.day = 20
        components.timeZone = TimeZone(secondsFromGMT: 0)

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let date = calendar.date(from: components)!
        let service = CleanupService(calendar: calendar, archiveBaseURL: URL(fileURLWithPath: "/tmp/studi0clean-test"))

        XCTAssertEqual(service.archiveFolderName(for: date), "2026-04-20")
    }

    func testUniqueArchiveDestinationAppendsNumericSuffix() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let service = CleanupService(
            fileManager: .default,
            trashService: TrashService(),
            archiveBaseURL: directory
        )

        let existing = directory.appendingPathComponent("Screenshot 2026-04-20 at 10.27.38 AM.png")
        try Data("existing".utf8).write(to: existing)

        let unique = service.uniqueArchiveDestinationURL(
            for: "Screenshot 2026-04-20 at 10.27.38 AM.png",
            in: directory
        )

        XCTAssertEqual(unique.lastPathComponent, "Screenshot 2026-04-20 at 10.27.38 AM 2.png")
    }

    func testArchiveQuickCleanMovesScreenshotIntoArchiveFolder() throws {
        let root = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }

        let screenshotURL = root.appendingPathComponent("Screenshot 2026-04-20 at 10.27.38 AM.png")
        try Data("hello".utf8).write(to: screenshotURL)

        let archiveRoot = root.appendingPathComponent("ArchiveRoot", isDirectory: true)
        let service = CleanupService(
            fileManager: .default,
            trashService: TrashService(),
            archiveBaseURL: archiveRoot
        )

        let result = service.performQuickClean(
            screenshots: [screenshotURL],
            mode: .archive,
            emptyTrashWithQuickClean: false
        )

        XCTAssertEqual(result.cleanedCount, 1)
        XCTAssertNil(result.errorText)
        XCTAssertFalse(FileManager.default.fileExists(atPath: screenshotURL.path))

        let archiveDirectory = service.archiveFolderURL()
        let archivedFile = archiveDirectory.appendingPathComponent(screenshotURL.lastPathComponent)
        XCTAssertTrue(FileManager.default.fileExists(atPath: archivedFile.path))
    }

    private func makeTemporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
}
