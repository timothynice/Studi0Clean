import AppKit
import Combine

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let monitor = DesktopScreenshotMonitor()
    private let settingsStore = SettingsStore()
    private let trashService = TrashService()
    private lazy var cleanupService = CleanupService(trashService: trashService)
    private let launchAtLoginManager = LaunchAtLoginManager()
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var cancellables = Set<AnyCancellable>()

    private var lastCleanupResult: CleanupResult?
    private var lastFeedbackMessage: String?
    private var explicitErrorMessage: String?

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureStatusItem()
        bindState()
        launchAtLoginManager.refresh()
        settingsStore.startAtLogin = launchAtLoginManager.isEnabled
        monitor.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        monitor.stop()
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else {
            return
        }

        button.image = BrandStatusIcon.statusItem(isDirty: false)
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleProportionallyDown
        button.target = self
        button.action = #selector(handleStatusItemInteraction(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.toolTip = "\(AppBrand.displayName): clean"
        button.setAccessibilityLabel(AppBrand.displayName)
    }

    private func bindState() {
        monitor.$state
            .combineLatest(monitor.$lastError)
            .sink { [weak self] state, error in
                self?.updateStatusItem(state: state, monitorError: error)
            }
            .store(in: &cancellables)

        launchAtLoginManager.$isEnabled
            .removeDuplicates()
            .sink { [weak self] isEnabled in
                self?.settingsStore.startAtLogin = isEnabled
            }
            .store(in: &cancellables)
    }

    private func updateStatusItem(state: DesktopState, monitorError: String?) {
        guard let button = statusItem.button else {
            return
        }

        button.image = BrandStatusIcon.statusItem(isDirty: state.isDirty)
        button.toolTip = tooltipText(for: state, monitorError: monitorError)
    }

    private func tooltipText(for state: DesktopState, monitorError: String?) -> String {
        if let monitorError {
            return "\(AppBrand.displayName): \(monitorError)"
        }

        if state.screenshotCount == 0 {
            return "\(AppBrand.displayName): clean"
        }

        let noun = state.screenshotCount == 1 ? "screenshot" : "screenshots"
        return "\(AppBrand.displayName): \(state.screenshotCount) \(noun) on Desktop"
    }

    @objc
    private func handleStatusItemInteraction(_ sender: Any?) {
        guard let event = NSApp.currentEvent else {
            runQuickClean(showNoopFeedback: false)
            return
        }

        let isSecondaryClick = event.type == .rightMouseUp
            || (event.type == .leftMouseUp && event.modifierFlags.contains(.control))

        if isSecondaryClick {
            presentContextMenu()
        } else {
            runQuickClean(showNoopFeedback: false)
        }
    }

    private func presentContextMenu() {
        let menu = buildMenu()
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false

        let statusLineItem = NSMenuItem(title: statusLineText(), action: nil, keyEquivalent: "")
        statusLineItem.isEnabled = false
        menu.addItem(statusLineItem)

        if let message = menuMessageText() {
            let messageItem = NSMenuItem(title: message, action: nil, keyEquivalent: "")
            messageItem.isEnabled = false
            menu.addItem(messageItem)
        }

        menu.addItem(.separator())

        menu.addItem(menuItem(title: "Quick Clean Now", action: #selector(quickCleanNow(_:))))
        menu.addItem(menuItem(title: "Empty Trash Now", action: #selector(emptyTrashNow(_:))))

        let actionItem = NSMenuItem(title: "Screenshot Action", action: nil, keyEquivalent: "")
        actionItem.submenu = buildCleanupModeMenu()
        menu.addItem(actionItem)

        let emptyTrashToggle = menuItem(
            title: "Empty Trash With Quick Clean",
            action: #selector(toggleEmptyTrashWithQuickClean(_:))
        )
        emptyTrashToggle.state = settingsStore.emptyTrashWithQuickClean ? .on : .off
        emptyTrashToggle.isEnabled = settingsStore.cleanupMode == .archive
        menu.addItem(emptyTrashToggle)

        menu.addItem(menuItem(title: "Open Archive Folder", action: #selector(openArchiveFolder(_:))))
        menu.addItem(.separator())

        let startAtLoginItem = menuItem(title: "Start on Login", action: #selector(toggleStartAtLogin(_:)))
        startAtLoginItem.state = launchAtLoginManager.isEnabled ? .on : .off
        menu.addItem(startAtLoginItem)

        menu.addItem(.separator())
        menu.addItem(menuItem(title: "Quit \(AppBrand.displayName)", action: #selector(quitApplication(_:))))

        return menu
    }

    private func buildCleanupModeMenu() -> NSMenu {
        let submenu = NSMenu()
        submenu.autoenablesItems = false

        for mode in CleanupMode.allCases {
            let item = menuItem(title: mode.menuTitle, action: #selector(selectCleanupMode(_:)))
            item.state = mode == settingsStore.cleanupMode ? .on : .off
            item.representedObject = mode.rawValue
            submenu.addItem(item)
        }

        return submenu
    }

    private func menuItem(title: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    private func statusLineText() -> String {
        let count = monitor.state.screenshotCount
        let mode = settingsStore.cleanupMode.statusLabel

        if count == 0 {
            return "Desktop clean • \(mode)"
        }

        let noun = count == 1 ? "screenshot" : "screenshots"
        return "\(count) \(noun) on Desktop • \(mode)"
    }

    private func menuMessageText() -> String? {
        if let explicitErrorMessage {
            return explicitErrorMessage
        }

        if let monitorError = monitor.lastError {
            return monitorError
        }

        if let launchError = launchAtLoginManager.lastError {
            return launchError
        }

        if let cleanupError = lastCleanupResult?.errorText {
            return cleanupError
        }

        return lastFeedbackMessage
    }

    @objc
    private func quickCleanNow(_ sender: Any?) {
        runQuickClean(showNoopFeedback: true)
    }

    private func runQuickClean(showNoopFeedback: Bool) {
        explicitErrorMessage = nil
        let currentState = monitor.refreshNow()

        guard !currentState.screenshotURLs.isEmpty else {
            if showNoopFeedback {
                lastCleanupResult = CleanupResult(
                    cleanedCount: 0,
                    action: settingsStore.cleanupMode,
                    trashEmptied: false,
                    errorText: nil
                )
                lastFeedbackMessage = "Desktop already clean."
            }
            return
        }

        let result = cleanupService.performQuickClean(
            screenshots: currentState.screenshotURLs,
            mode: settingsStore.cleanupMode,
            emptyTrashWithQuickClean: settingsStore.cleanupMode == .archive && settingsStore.emptyTrashWithQuickClean
        )

        lastCleanupResult = result
        lastFeedbackMessage = result.summaryText
        explicitErrorMessage = result.errorText
        monitor.refresh()
    }

    @objc
    private func emptyTrashNow(_ sender: Any?) {
        do {
            try trashService.emptyTrash()
            explicitErrorMessage = nil
            lastFeedbackMessage = "Trash emptied."
        } catch {
            explicitErrorMessage = error.localizedDescription
        }
    }

    @objc
    private func selectCleanupMode(_ sender: NSMenuItem) {
        guard
            let rawValue = sender.representedObject as? String,
            let mode = CleanupMode(rawValue: rawValue)
        else {
            return
        }

        if mode == .deleteForever, !settingsStore.hasConfirmedDeleteForever() {
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "Enable Delete Forever?"
            alert.informativeText = "Delete Forever permanently removes matching Desktop screenshots without sending them to Trash."
            alert.addButton(withTitle: "Enable Delete Forever")
            alert.addButton(withTitle: "Cancel")

            guard alert.runModal() == .alertFirstButtonReturn else {
                return
            }

            settingsStore.markDeleteForeverConfirmed()
        }

        settingsStore.cleanupMode = mode
        explicitErrorMessage = nil
        lastFeedbackMessage = "Screenshot action set to \(mode.menuTitle)."
    }

    @objc
    private func toggleEmptyTrashWithQuickClean(_ sender: Any?) {
        guard settingsStore.cleanupMode == .archive else {
            return
        }

        settingsStore.emptyTrashWithQuickClean.toggle()
        explicitErrorMessage = nil
        lastFeedbackMessage = settingsStore.emptyTrashWithQuickClean
            ? "Quick Clean will also empty Trash after archiving."
            : "Quick Clean will no longer empty Trash automatically."
    }

    @objc
    private func openArchiveFolder(_ sender: Any?) {
        do {
            let archiveRootURL = try cleanupService.ensureArchiveRootExists()
            NSWorkspace.shared.open(archiveRootURL)
            explicitErrorMessage = nil
        } catch {
            explicitErrorMessage = error.localizedDescription
        }
    }

    @objc
    private func toggleStartAtLogin(_ sender: Any?) {
        let nextValue = !launchAtLoginManager.isEnabled
        launchAtLoginManager.setEnabled(nextValue)
        settingsStore.startAtLogin = launchAtLoginManager.isEnabled

        if let launchError = launchAtLoginManager.lastError {
            explicitErrorMessage = launchError
        } else {
            explicitErrorMessage = nil
            lastFeedbackMessage = launchAtLoginManager.isEnabled
                ? "Start on Login enabled."
                : "Start on Login disabled."
        }
    }

    @objc
    private func quitApplication(_ sender: Any?) {
        NSApp.terminate(nil)
    }
}
