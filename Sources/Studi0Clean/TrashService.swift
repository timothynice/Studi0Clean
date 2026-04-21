import AppKit
import Foundation

final class TrashService {
    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    func moveToTrash(_ url: URL) throws {
        try fileManager.trashItem(at: url, resultingItemURL: nil)
    }

    func emptyTrash() throws {
        guard let script = NSAppleScript(source: #"tell application "Finder" to empty the trash"#) else {
            throw TrashServiceError.finderFailure("Studi0Clean couldn't prepare Finder automation for Trash cleanup.")
        }

        var errorInfo: NSDictionary?
        script.executeAndReturnError(&errorInfo)

        guard let errorInfo else {
            return
        }

        let code = errorInfo[NSAppleScript.errorNumber] as? Int ?? 0
        let message = (errorInfo[NSAppleScript.errorMessage] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)

        if code == -1743 || (message?.lowercased().contains("not authorized") ?? false) {
            throw TrashServiceError.automationPermissionDenied
        }

        throw TrashServiceError.finderFailure(
            message ?? "Finder couldn't empty Trash."
        )
    }
}

enum TrashServiceError: LocalizedError {
    case automationPermissionDenied
    case finderFailure(String)

    var errorDescription: String? {
        switch self {
        case .automationPermissionDenied:
            return "Studi0Clean needs permission to control Finder to empty Trash. Allow Finder automation in System Settings > Privacy & Security > Automation."
        case .finderFailure(let message):
            return message
        }
    }
}
