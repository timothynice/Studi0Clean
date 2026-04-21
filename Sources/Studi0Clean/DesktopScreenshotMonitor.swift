import Combine
import Darwin
import Foundation

enum ScreenshotNameMatcher {
    private static let pattern = try! NSRegularExpression(
        pattern: #"^Screenshot \d{4}-\d{2}-\d{2} at \d{1,2}\.\d{2}\.\d{2} ?(?:AM|PM)(?: \(\d+\))?\.png$"#
    )

    static func matches(_ filename: String) -> Bool {
        let normalized = filename
            .replacingOccurrences(of: "\u{202F}", with: " ")
            .replacingOccurrences(of: "\u{00A0}", with: " ")
        let range = NSRange(normalized.startIndex..., in: normalized)
        return pattern.firstMatch(in: normalized, options: [], range: range) != nil
    }
}

@MainActor
final class DesktopScreenshotMonitor: ObservableObject {
    @Published private(set) var state = DesktopState.empty
    @Published private(set) var lastError: String?

    private let desktopURL: URL
    private let refreshQueue = DispatchQueue(label: "com.studi0clean.desktop-monitor")
    private var directoryMonitor: DispatchSourceFileSystemObject?
    private var directoryFileDescriptor: CInt = -1

    init(desktopURL: URL? = nil) {
        let fileManager = FileManager.default
        self.desktopURL = desktopURL ?? fileManager.homeDirectoryForCurrentUser.appendingPathComponent("Desktop", isDirectory: true)
    }

    func start() {
        refresh()
        startDirectoryWatcher()
    }

    func stop() {
        directoryMonitor?.cancel()
        directoryMonitor = nil
        if directoryFileDescriptor >= 0 {
            close(directoryFileDescriptor)
            directoryFileDescriptor = -1
        }
    }

    func refresh() {
        let desktopURL = self.desktopURL

        refreshQueue.async { [weak self] in
            let result = Self.scanDesktop(desktopURL: desktopURL)
            Task { @MainActor in
                self?.apply(result: result)
            }
        }
    }

    @discardableResult
    func refreshNow() -> DesktopState {
        let result = Self.scanDesktop(desktopURL: desktopURL)
        return apply(result: result)
    }

    private func startDirectoryWatcher() {
        stop()

        let descriptor = open(desktopURL.path, O_EVTONLY)
        guard descriptor >= 0 else {
            lastError = "Studi0Clean couldn't watch your Desktop. Check Desktop folder access in System Settings > Privacy & Security > Files and Folders."
            return
        }

        directoryFileDescriptor = descriptor

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor,
            eventMask: [.attrib, .delete, .extend, .link, .rename, .revoke, .write],
            queue: refreshQueue
        )

        source.setEventHandler { [weak self] in
            self?.refresh()
        }

        source.setCancelHandler { [weak self] in
            guard let self else {
                return
            }

            if self.directoryFileDescriptor >= 0 {
                close(self.directoryFileDescriptor)
                self.directoryFileDescriptor = -1
            }
        }

        directoryMonitor = source
        source.resume()
    }

    private func apply(result: Result<DesktopState, Error>) -> DesktopState {
        switch result {
        case .success(let state):
            self.state = state
            lastError = nil
            return state
        case .failure(let error):
            state = .empty
            lastError = Self.userFacingMessage(for: error)
            return state
        }
    }

    nonisolated
    private static func scanDesktop(desktopURL: URL) -> Result<DesktopState, Error> {
        do {
            let fileManager = FileManager.default
            let entries = try fileManager.contentsOfDirectory(
                at: desktopURL,
                includingPropertiesForKeys: [.isRegularFileKey],
                options: [.skipsHiddenFiles]
            )

            let screenshots = try entries.filter { url in
                let resourceValues = try url.resourceValues(forKeys: [.isRegularFileKey])
                return resourceValues.isRegularFile == true && ScreenshotNameMatcher.matches(url.lastPathComponent)
            }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }

            return .success(DesktopState(screenshotURLs: screenshots, lastUpdatedAt: Date()))
        } catch {
            return .failure(error)
        }
    }

    nonisolated
    private static func userFacingMessage(for error: Error) -> String {
        let nsError = error as NSError
        if nsError.domain == NSCocoaErrorDomain, nsError.code == NSFileReadNoPermissionError {
            return "Studi0Clean needs permission to read your Desktop. Allow Desktop access in System Settings > Privacy & Security > Files and Folders."
        }

        return "Studi0Clean couldn't scan your Desktop: \(error.localizedDescription)"
    }
}
