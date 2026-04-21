import Foundation

enum CleanupMode: String, CaseIterable, Sendable {
    case archive
    case moveToTrash
    case deleteForever

    var menuTitle: String {
        switch self {
        case .archive:
            return "Archive"
        case .moveToTrash:
            return "Move to Trash"
        case .deleteForever:
            return "Delete Forever"
        }
    }

    var statusLabel: String {
        switch self {
        case .archive:
            return "Archive"
        case .moveToTrash:
            return "Trash"
        case .deleteForever:
            return "Delete Forever"
        }
    }

    var resultVerb: String {
        switch self {
        case .archive:
            return "Archived"
        case .moveToTrash:
            return "Moved to Trash"
        case .deleteForever:
            return "Deleted"
        }
    }
}

struct DesktopState: Equatable, Sendable {
    var screenshotURLs: [URL]
    var lastUpdatedAt: Date

    var screenshotCount: Int {
        screenshotURLs.count
    }

    var isDirty: Bool {
        !screenshotURLs.isEmpty
    }

    static let empty = DesktopState(screenshotURLs: [], lastUpdatedAt: .distantPast)
}

struct CleanupResult: Equatable, Sendable {
    let cleanedCount: Int
    let action: CleanupMode
    let trashEmptied: Bool
    let errorText: String?

    var summaryText: String {
        if cleanedCount == 0 {
            return "Desktop already clean."
        }

        let noun = cleanedCount == 1 ? "screenshot" : "screenshots"
        let suffix = trashEmptied ? " and emptied Trash" : ""
        return "\(action.resultVerb) \(cleanedCount) \(noun)\(suffix)."
    }
}
