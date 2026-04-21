import Combine
import Foundation

@MainActor
final class SettingsStore: ObservableObject {
    @Published var cleanupMode: CleanupMode {
        didSet {
            defaults.set(cleanupMode.rawValue, forKey: Keys.cleanupMode)
        }
    }

    @Published var emptyTrashWithQuickClean: Bool {
        didSet {
            defaults.set(emptyTrashWithQuickClean, forKey: Keys.emptyTrashWithQuickClean)
        }
    }

    @Published var startAtLogin: Bool {
        didSet {
            defaults.set(startAtLogin, forKey: Keys.startAtLogin)
        }
    }

    private let defaults: UserDefaults
    private var deleteForeverConfirmed: Bool

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        cleanupMode = CleanupMode(rawValue: defaults.string(forKey: Keys.cleanupMode) ?? "") ?? .archive
        emptyTrashWithQuickClean = defaults.bool(forKey: Keys.emptyTrashWithQuickClean)
        startAtLogin = defaults.bool(forKey: Keys.startAtLogin)
        deleteForeverConfirmed = defaults.bool(forKey: Keys.deleteForeverConfirmed)
    }

    func hasConfirmedDeleteForever() -> Bool {
        deleteForeverConfirmed
    }

    func markDeleteForeverConfirmed() {
        deleteForeverConfirmed = true
        defaults.set(true, forKey: Keys.deleteForeverConfirmed)
    }
}

private enum Keys {
    static let cleanupMode = "cleanupMode"
    static let emptyTrashWithQuickClean = "emptyTrashWithQuickClean"
    static let startAtLogin = "startAtLogin"
    static let deleteForeverConfirmed = "deleteForeverConfirmed"
}
