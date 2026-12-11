import AppKit
import OSLog

private let appLogger = Logger(
    subsystem: Bundle.main.bundleIdentifier ?? "app.gallaxy.tts.local",
    category: "App"
)

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var responsivenessActivity: NSObjectProtocol?
    private let router = SpeechRequestRouter.shared
    private lazy var previousApplicationTracker = PreviousApplicationTracker(
        ownBundleIdentifier: Bundle.main.bundleIdentifier ?? "app.gallaxy.tts.local"
    )
    private lazy var hotkeyController = HotkeyController(router: router)
    private lazy var widgetWindow = WidgetWindowController(
        router: router,
        hotkeyController: hotkeyController,
        playHandler: { [weak self] completion in self?.playFromWidget(completion) }
    )

    func applicationWillFinishLaunching(_ notification: Notification) {
        router.warmUp()
        NSApp.setActivationPolicy(.regular)
        FontRegistrar.registerBundledFonts()
        previousApplicationTracker.start()
        setupMainMenu()
        widgetWindow.showWindow(nil)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        ServiceProvider.shared.router = router
        NSApp.servicesProvider = ServiceProvider.shared
        hotkeyController.start()
        DispatchQueue.main.async { [weak self] in
            self?.setupStatusItem()
            NSUpdateDynamicServices()
        }
        beginResponsivenessActivity()
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(systemDidWake),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        widgetWindow.showWindow(nil)
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let responsivenessActivity {
            ProcessInfo.processInfo.endActivity(responsivenessActivity)
        }
    }

    private func setupMainMenu() {
        let menu = NSMenu()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit Gallaxy TTS", action: #selector(quit), keyEquivalent: "q").target = self
        let appItem = NSMenuItem()
        appItem.submenu = appMenu
        menu.addItem(appItem)
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Paste and Speak", action: #selector(paste(_:)), keyEquivalent: "v").target = self
        let editItem = NSMenuItem()
        editItem.submenu = edit
        menu.addItem(editItem)
        NSApp.mainMenu = menu
    }

    @objc func paste(_ sender: Any?) {
        speakClipboard()
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.toolTip = "Gallaxy TTS"
            if let image = statusBarImage() {
                button.image = image
                button.imagePosition = .imageOnly
            } else {
                item.length = NSStatusItem.variableLength
                button.title = "GT"
            }
        }

        let menu = NSMenu()
        let speakSelectionItem = NSMenuItem(title: "Speak Selection", action: #selector(speakSelection), keyEquivalent: " ")
        speakSelectionItem.keyEquivalentModifierMask = [.option]
        menu.addItem(speakSelectionItem)
        menu.addItem(NSMenuItem(title: "Speak Clipboard", action: #selector(speakClipboard), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Stop Speaking", action: #selector(stopSpeaking), keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Show Widget", action: #selector(showWidget), keyEquivalent: "w"))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Gallaxy TTS", action: #selector(quit), keyEquivalent: "q"))

        for menuItem in menu.items {
            menuItem.target = self
        }

        item.menu = menu
        statusItem = item
    }

    private func statusBarImage() -> NSImage? {
        guard let url = Bundle.main.url(forResource: "GallaxyTTS", withExtension: "icns"),
              let image = NSImage(contentsOf: url) else {
            return nil
        }

        image.size = NSSize(width: 18, height: 18)
        image.isTemplate = false
        return image
    }

    private func beginResponsivenessActivity() {
        responsivenessActivity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep,
            reason: "Keep Gallaxy TTS speech playback responsive."
        )
    }

    @objc private func speakSelection() {
        hotkeyController.speakCurrentSelection(from: previousApplicationTracker.lastNonGallaxyTTSApplication)
    }

    private func playFromWidget(_ completion: @escaping (WidgetPlayResult) -> Void) {
        if let text = clipboardText() {
            completion(.clipboard(text))
            return
        }
        hotkeyController.readQuickSelection(from: previousApplicationTracker.lastNonGallaxyTTSApplication) { text in
            completion(text.map(WidgetPlayResult.selection) ?? .empty)
        }
    }

    @objc private func speakClipboard() {
        guard let text = clipboardText() else { NSSound.beep(); return }
        widgetWindow.speakPastedText(text)
    }

    private func clipboardText() -> String? {
        guard let text = NSPasteboard.general.string(forType: .string) else {
            return nil
        }

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    @objc private func stopSpeaking() {
        router.stop()
    }

    @objc private func systemDidWake() {
        appLogger.info("System wake detected; refreshing speech engines")
        router.prepareAfterWake()
    }

    @objc private func showWidget() {
        NSApp.activate(ignoringOtherApps: true)
        widgetWindow.showWindow(nil)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
