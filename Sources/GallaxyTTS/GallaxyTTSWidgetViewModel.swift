import AppKit
import Carbon
import QuartzCore
import SwiftUI

@MainActor
final class GallaxyTTSWidgetViewModel: ObservableObject {
    @Published var speed: Double
    @Published var status: String
    @Published var isSpeaking = false
    @Published var isPaused = false
    @Published var isPinned = false
    @Published var leftDrawerExpanded = false
    @Published var rightDrawerExpanded = false
    @Published var caption = ""
    // Meter ticks should redraw only the speaker cones.
    let meter = SpeakerMeter()
    @Published var currentClipboardClip: ClipboardClip?
    @Published var recentClipboardClips: [ClipboardClip] = []
    @Published var rightDrawerMode: RightDrawerMode = .clips
    @Published var hotkeyDraft: HotkeyConfiguration
    @Published var isCapturingHotkey = false
    @Published var hotkeyMessage = ""
    @Published var consoleLines: [String] = []
    @Published private(set) var shortcutLabel: String

    weak var window: NSWindow?
    private let router: SpeechRequestRouter
    private let hotkeyController: HotkeyController
    private let playHandler: (@escaping (WidgetPlayResult) -> Void) -> Void
    private let defaults = UserDefaults.standard
    private let pinnedDefaultsKey = "widgetPinned"
    private let leftDrawerDefaultsKey = "leftDrawerExpanded"
    private let rightDrawerDefaultsKey = "rightDrawerExpanded"
    private let clipboardHistoryDefaultsKey = "clipboardHistory"
    private let maxClipboardHistory = 8
    private let maxStoredClipCharacters = 16_000
    private var hasStartedPlayback = false
    private var clipboardHistory: [ClipboardClip] = []

    static let sideSpeakerWidth: CGFloat = 118
    static let mainDeckWidth: CGFloat = 430
    static let drawerPanelWidth: CGFloat = 238
    static let drawerPanelHeight: CGFloat = 310
    static let interSectionOverlap: CGFloat = 22
    static let widgetHeight: CGFloat = 350
    static let drawerAnimationDuration: TimeInterval = 0.22
    static let minimumWidgetScale: CGFloat = 0.5
    static let maximumWidgetScale: CGFloat = 1.4
    static let collapsedWindowWidth: CGFloat = (sideSpeakerWidth * 2) + mainDeckWidth - (interSectionOverlap * 2)
    static let drawerWidthDelta: CGFloat = drawerPanelWidth - interSectionOverlap

    static func minimumWindowSize(for baseWidgetWidth: CGFloat) -> NSSize {
        NSSize(
            width: baseWidgetWidth * minimumWidgetScale,
            height: widgetHeight * minimumWidgetScale
        )
    }

    static func clampedWidgetScale(_ scale: CGFloat) -> CGFloat {
        min(maximumWidgetScale, max(minimumWidgetScale, scale))
    }

    init(
        router: SpeechRequestRouter,
        hotkeyController: HotkeyController,
        playHandler: @escaping (@escaping (WidgetPlayResult) -> Void) -> Void
    ) {
        self.router = router
        self.hotkeyController = hotkeyController
        self.playHandler = playHandler
        let shortcut = HotkeyConfiguration.load()
        self.shortcutLabel = shortcut.displayLabel
        self.hotkeyDraft = shortcut
        self.speed = router.speechSpeedMultiplier
        self.status = router.statusLine
        self.isPinned = defaults.bool(forKey: pinnedDefaultsKey)
        self.leftDrawerExpanded = defaults.bool(forKey: leftDrawerDefaultsKey)
        self.rightDrawerExpanded = defaults.bool(forKey: rightDrawerDefaultsKey)
        clearPersistedClipboardHistory()
        caption = router.currentCaption
        router.captionHandler = { [weak self] caption in
            self?.caption = caption
        }
        router.activityHandler = { [weak self] in self?.refresh() }
        router.levelHandler = { [weak meter] level in meter?.level = level }
        if router.lastError != nil || router.isSpeaking || router.isPaused { refresh() }
    }

    func refresh() {
        let wasReading = status == "Reading text"
        speed = router.speechSpeedMultiplier
        status = router.statusLine
        isSpeaking = router.isSpeaking
        isPaused = router.isPaused
        if !isSpeaking && !isPaused {
            meter.level = 0
        }
        if status == "Reading text" {
            consoleLines = ["> checking selected text"]
        } else if let error = router.lastError {
            consoleLines = ["GALLAXY TTS CONSOLE", "> Kokoro unavailable", "> \(error)"]
            hasStartedPlayback = false
        } else if isSpeaking || isPaused {
            if wasReading || consoleLines.isEmpty {
                consoleLines = ["> preparing local speech"]
            }
            hasStartedPlayback = true
        } else if wasReading {
            consoleLines = []
        } else if hasStartedPlayback {
            consoleLines = [
                "GALLAXY TTS CONSOLE",
                "> ready",
                "> playback finished"
            ]
            hasStartedPlayback = false
        }
    }

    func play() {
        if router.resume() {
            consoleLines = ["> resumed playback"]
            return
        }

        playHandler { [weak self] result in
            guard let self else { return }
            switch result {
            case .selection(let text):
                self.speakText(text, source: "selection")
            case .clipboard(let text):
                self.speakText(text, source: "clipboard")
            case .empty:
                self.status = "No text found"
                self.consoleLines = ["> no text found", "> copy text and press Command-V"]
                NSSound.beep()
            }
        }
    }

    func stop() {
        if !router.isPaused && router.pause() {
            consoleLines = ["> paused", "> press play to continue"]
        } else {
            router.stop()
            status = "Stopped"
            consoleLines = ["> stopped"]
        }
    }

    func slower() {
        speed = max(0.75, speed - 0.05)
        commitSpeed()
    }

    func faster() {
        speed = min(1.6, speed + 0.05)
        commitSpeed()
    }

    func setPinned(_ pinned: Bool) {
        isPinned = pinned
        defaults.set(pinned, forKey: pinnedDefaultsKey)
        applyPinnedWindowLevel()
        if pinned {
            window?.orderFrontRegardless()
        }
    }

    func applyPinnedWindowLevel() {
        if let panel = window as? NSPanel {
            panel.isFloatingPanel = isPinned
            panel.hidesOnDeactivate = false
        }
        window?.level = isPinned ? .statusBar : .normal
        window?.collectionBehavior = isPinned
            ? [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            : [.fullScreenAuxiliary]
    }

    func commitSpeed() {
        router.speechSpeedMultiplier = speed
    }

    func setDrawerExpanded(_ side: SpeakerRackSide, _ expanded: Bool) {
        guard (side == .left ? leftDrawerExpanded : rightDrawerExpanded) != expanded else { return }
        let oldWidth = widgetWidth
        let oldOffset = Self.mainDeckXOffset(leftDrawerExpanded: leftDrawerExpanded)
        switch side {
        case .left:
            leftDrawerExpanded = expanded
            defaults.set(expanded, forKey: leftDrawerDefaultsKey)
        case .right:
            rightDrawerExpanded = expanded
            defaults.set(expanded, forKey: rightDrawerDefaultsKey)
            if !expanded { isCapturingHotkey = false }
        }
        guard let window else { return }
        let scale = currentWindowScale(previousWidgetWidth: oldWidth)
        let deckX = window.frame.minX + oldOffset * scale
        var frame = window.frame
        frame.size = NSSize(width: widgetWidth * scale, height: Self.widgetHeight * scale)
        frame.origin.x = deckX - Self.mainDeckXOffset(leftDrawerExpanded: leftDrawerExpanded) * scale
        if let visible = window.screen?.visibleFrame {
            frame.origin.x = max(visible.minX, min(frame.minX, visible.maxX - frame.width))
        }
        updateWindowResizeConstraints()
        window.setFrame(frame, display: false)
    }

    func speakClip(_ clip: ClipboardClip) {
        speakText(clip.text, source: clip.source)
    }

    func speakText(_ text: String, source: String) {
        rememberClip(text, source: source)
        setSpeakingConsole(source: source, text: text)
        router.speak(text, source: source)
    }

    private func rememberClip(_ text: String, source: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let storedText = trimmedStoredText(trimmed)
        clipboardHistory.removeAll { $0.text == storedText }
        clipboardHistory.insert(ClipboardClip(text: storedText, source: source), at: 0)
        if clipboardHistory.count > maxClipboardHistory {
            clipboardHistory = Array(clipboardHistory.prefix(maxClipboardHistory))
        }
        currentClipboardClip = clipboardHistory.first
        updateRecentClipboardClips()
    }

    private func trimmedStoredText(_ text: String) -> String {
        return String(text.prefix(maxStoredClipCharacters))
    }

    private func clearPersistedClipboardHistory() {
        defaults.removeObject(forKey: clipboardHistoryDefaultsKey)
    }

    private func updateRecentClipboardClips() {
        recentClipboardClips = Array(clipboardHistory.dropFirst())
    }

    func captureHotkey(_ configuration: HotkeyConfiguration) {
        hotkeyDraft = configuration
        isCapturingHotkey = false
        hotkeyMessage = "READY TO SAVE"
    }

    func saveHotkey() {
        switch hotkeyController.updateHotkey(to: hotkeyDraft) {
        case .success:
            shortcutLabel = hotkeyDraft.displayLabel
            hotkeyMessage = "SAVED"
        case .failure(let error):
            switch error {
            case .registrationFailed:
                hotkeyMessage = "SHORTCUT UNAVAILABLE"
            }
            NSSound.beep()
        }
    }

    private static func mainDeckXOffset(leftDrawerExpanded: Bool) -> CGFloat {
        sideSpeakerWidth
            - interSectionOverlap
            + (leftDrawerExpanded ? drawerWidthDelta : 0)
    }

    private func currentWindowScale(previousWidgetWidth: CGFloat) -> CGFloat {
        guard let window else { return 1 }
        let widthScale = window.frame.width / max(1, previousWidgetWidth)
        let heightScale = window.frame.height / Self.widgetHeight
        return Self.clampedWidgetScale(min(widthScale, heightScale))
    }

    func updateWindowResizeConstraints() {
        let baseWidgetWidth = widgetWidth
        guard let window else { return }
        let minimumSize = Self.minimumWindowSize(for: baseWidgetWidth)
        window.minSize = minimumSize
        window.contentMinSize = minimumSize
        window.maxSize = NSSize(
            width: baseWidgetWidth * Self.maximumWidgetScale,
            height: Self.widgetHeight * Self.maximumWidgetScale
        )
        window.contentAspectRatio = NSSize(width: baseWidgetWidth, height: Self.widgetHeight)
    }

    var activityLabel: String {
        if router.lastError != nil { return "KOKORO UNAVAILABLE" }
        if isPaused {
            return "PAUSED"
        }
        if status == "Loading local voice" { return "WARMING UP" }
        if status == "Reading text" { return "READING" }
        if status == "Preparing voice" {
            return "PREPARING"
        }
        if isSpeaking {
            return "SPEAKING"
        }
        switch status {
        case "No text found":
            return "NO TEXT"
        case "Starting":
            return "STARTING"
        case "Stopped":
            return "STOPPED"
        default:
            break
        }
        return "READY"
    }

    var widgetWidth: CGFloat {
        Self.collapsedWindowWidth
            + (leftDrawerExpanded ? Self.drawerWidthDelta : 0)
            + (rightDrawerExpanded ? Self.drawerWidthDelta : 0)
    }

    private func setSpeakingConsole(source: String, text: String) {
        consoleLines = [
            "GALLAXY TTS CONSOLE",
            "> source: \(source)",
            "> chars: \(text.count)",
            "> \(previewText(from: text))"
        ]
    }

    private func previewText(from text: String) -> String {
        let collapsed = text.prefix(512)
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
        guard !collapsed.isEmpty else {
            return "(empty)"
        }

        let limit = 260
        if collapsed.count > limit {
            return String(collapsed.prefix(limit)) + " ..."
        }
        return collapsed
    }
}
