import AppKit

/// Run in a separately signed bundle with isolated preferences. The test
/// never reads the clipboard or a user's selection.
@main @MainActor
struct AppLaunchSmoke {
    static func main() {
        let started = ProcessInfo.processInfo.systemUptime
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        let output = URL(fileURLWithPath: CommandLine.arguments[1])
        let router = SpeechRequestRouter.shared
        let defaults = UserDefaults.standard
        for key in ["leftDrawerExpanded", "rightDrawerExpanded", "widgetPinned"] {
            defaults.set(false, forKey: key)
        }

        Task { @MainActor in
            func elapsed() -> Int { Int((ProcessInfo.processInfo.systemUptime - started) * 1000) }
            @MainActor func finish(_ message: String) {
                try! message.write(to: output.appendingPathExtension("txt"), atomically: true, encoding: .utf8)
                app.terminate(nil)
            }
            guard let window = app.windows.first(where: { $0.isVisible && $0.title == "Gallaxy TTS" }),
                  let view = window.contentView,
                  window.frame.size == NSSize(width: 622, height: 350) else {
                finish("FAIL — initial widget size or visibility")
                return
            }
            window.displayIfNeeded()
            let visible = elapsed()
            @MainActor func click(_ x: CGFloat, _ y: CGFloat) async {
                let point = NSPoint(x: x, y: window.frame.height - y)
                for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                    let event = NSEvent.mouseEvent(with: type, location: point, modifierFlags: [],
                        timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                        context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!
                    app.sendEvent(event)
                    try? await Task.sleep(for: .milliseconds(40))
                }
                try? await Task.sleep(for: .milliseconds(280))
            }
            try? await Task.sleep(for: .milliseconds(200))
            let original = window.frame
            await click(19, 175)
            guard window.frame.width == 838, window.frame.maxX == original.maxX else {
                finish("FAIL — left drawer did not preserve deck position")
                return
            }
            await click(window.frame.width - 19, 175)
            guard window.frame.width == 1054 else {
                finish("FAIL — right drawer did not open")
                return
            }
            await click(window.frame.width - 155, 55)
            guard view.subtreeContainsRecorder else {
                finish("FAIL — Hotkey tab did not reveal its input")
                return
            }
            await click(19, 175)
            await click(window.frame.width - 19, 175)
            await click(494, 302)
            guard window.frame == original, defaults.bool(forKey: "widgetPinned") else {
                finish("FAIL — drawer close or pin")
                return
            }
            while router.isWarmingUp, elapsed() < 30_000 {
                try? await Task.sleep(for: .milliseconds(20))
            }
            guard !router.isWarmingUp, router.lastError == nil else {
                finish("FAIL — \(router.lastError ?? "voice warmup timeout")")
                return
            }
            let play = elapsed()
            router.speak("Read along, and follow the punctuation.", source: "launch-smoke")
            var captions = Set<String>()
            var latency: Int?
            // AVAudioPlayer can stop reporting isPlaying a run-loop turn
            // before its delegate clears the final caption.
            while router.isSpeaking || !router.currentCaption.isEmpty, elapsed() - play < 15_000 {
                if !router.currentCaption.isEmpty {
                    captions.insert(router.currentCaption)
                    if latency == nil, let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                        latency = elapsed() - play
                        view.cacheDisplay(in: view.bounds, to: bitmap)
                        try? bitmap.representation(using: .png, properties: [:])?.write(to: output.appendingPathExtension("png"))
                        await click(194, 302)
                        guard router.isPaused else {
                            finish("FAIL — pause button")
                            return
                        }
                        await click(139, 302)
                        guard !router.isPaused && router.isSpeaking else {
                            finish("FAIL — resume button")
                            return
                        }
                    }
                }
                try? await Task.sleep(for: .milliseconds(10))
            }
            guard captions.count >= 2, let latency, router.currentCaption.isEmpty,
                  !router.isSpeaking, router.lastError == nil else {
                finish("FAIL — \(router.lastError ?? router.statusLine), captions=\(captions.count), elapsed=\(elapsed() - play) ms")
                return
            }
            finish("PASS — visible widget at \(visible) ms, both drawers, Hotkey tab, pin, pause and resume, first caption after \(latency) ms, playback completed")
        }
        app.run()
    }
}

private extension NSView {
    var subtreeContainsRecorder: Bool {
        self is HotkeyRecorderNSView || subviews.contains { $0.subtreeContainsRecorder }
    }
}
