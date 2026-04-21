import Foundation

final class CleanupService {
    private let fileManager: FileManager
    private let trashService: TrashService
    private let calendar: Calendar
    private let archiveBaseURL: URL

    init(
        fileManager: FileManager = .default,
        trashService: TrashService = TrashService(),
        calendar: Calendar = .current,
        archiveBaseURL: URL? = nil
    ) {
        self.fileManager = fileManager
        self.trashService = trashService
        self.calendar = calendar
        self.archiveBaseURL = archiveBaseURL ?? fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Pictures", isDirectory: true)
            .appendingPathComponent("Studi0Clean", isDirectory: true)
            .appendingPathComponent("Screenshots", isDirectory: true)
    }

    var archiveRootURL: URL {
        archiveBaseURL
    }

    func ensureArchiveRootExists() throws -> URL {
        try fileManager.createDirectory(at: archiveRootURL, withIntermediateDirectories: true)
        return archiveRootURL
    }

    func performQuickClean(
        screenshots: [URL],
        mode: CleanupMode,
        emptyTrashWithQuickClean: Bool
    ) -> CleanupResult {
        guard !screenshots.isEmpty else {
            return CleanupResult(cleanedCount: 0, action: mode, trashEmptied: false, errorText: nil)
        }

        var cleanedCount = 0
        var failures: [String] = []

        for screenshotURL in screenshots {
            do {
                switch mode {
                case .archive:
                    try archive(screenshotURL)
                case .moveToTrash:
                    try trashService.moveToTrash(screenshotURL)
                case .deleteForever:
                    try fileManager.removeItem(at: screenshotURL)
                }
                cleanedCount += 1
            } catch {
                failures.append("\(screenshotURL.lastPathComponent): \(error.localizedDescription)")
            }
        }

        var trashEmptied = false
        if mode == .archive, emptyTrashWithQuickClean, cleanedCount > 0 {
            do {
                try trashService.emptyTrash()
                trashEmptied = true
            } catch {
                failures.append(error.localizedDescription)
            }
        }

        return CleanupResult(
            cleanedCount: cleanedCount,
            action: mode,
            trashEmptied: trashEmptied,
            errorText: summarizeFailures(failures)
        )
    }

    func archiveFolderURL(for date: Date = Date()) -> URL {
        archiveRootURL.appendingPathComponent(archiveFolderName(for: date), isDirectory: true)
    }

    func archiveFolderName(for date: Date) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 0
        let month = components.month ?? 0
        let day = components.day ?? 0
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    func uniqueArchiveDestinationURL(for originalFilename: String, in directoryURL: URL) -> URL {
        let stem = (originalFilename as NSString).deletingPathExtension
        let ext = (originalFilename as NSString).pathExtension

        var candidate = directoryURL.appendingPathComponent(originalFilename)
        var suffix = 2

        while fileManager.fileExists(atPath: candidate.path) {
            let nextFilename: String
            if ext.isEmpty {
                nextFilename = "\(stem) \(suffix)"
            } else {
                nextFilename = "\(stem) \(suffix).\(ext)"
            }

            candidate = directoryURL.appendingPathComponent(nextFilename)
            suffix += 1
        }

        return candidate
    }

    private func archive(_ screenshotURL: URL) throws {
        let destinationDirectory = archiveFolderURL()
        try fileManager.createDirectory(at: destinationDirectory, withIntermediateDirectories: true)
        let destinationURL = uniqueArchiveDestinationURL(
            for: screenshotURL.lastPathComponent,
            in: destinationDirectory
        )
        try fileManager.moveItem(at: screenshotURL, to: destinationURL)
    }

    private func summarizeFailures(_ failures: [String]) -> String? {
        guard !failures.isEmpty else {
            return nil
        }

        if failures.count == 1, let only = failures.first {
            return only
        }

        return "\(failures.count) cleanup steps failed. \(failures[0])"
    }
}
