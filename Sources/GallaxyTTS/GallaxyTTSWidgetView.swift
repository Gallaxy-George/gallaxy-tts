import AppKit
import Carbon
import QuartzCore
import SwiftUI

// Grow the panel before sliding out, shrink it only after sliding in. Keeping
// the deck outside the animated subtree also keeps AppKit's slider stationary.
private struct DrawerWing: View {
    typealias Layout = GallaxyTTSWidgetViewModel
    @ObservedObject var viewModel: Layout
    let side: SpeakerRackSide
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = Phase.resting
    private enum Phase { case resting, opening, closing }

    private var expanded: Bool {
        side == .left ? viewModel.leftDrawerExpanded : viewModel.rightDrawerExpanded
    }

    private var motion: Animation {
        .timingCurve(0.2, 0.78, 0.24, 1, duration: Layout.drawerAnimationDuration)
    }

    var body: some View {
        let width = Layout.sideSpeakerWidth
        let overlap = Layout.interSectionOverlap
        let delta = Layout.drawerWidthDelta
        let left = side == .left
        ZStack(alignment: .topLeading) {
            if expanded {
                Group {
                    if left {
                        VoiceProviderPanel()
                    } else {
                        SlideoutRackPanel(viewModel: viewModel)
                    }
                }
                .frame(width: Layout.drawerPanelWidth, height: Layout.drawerPanelHeight)
                .offset(x: left ? width - overlap : -delta)
                .allowsHitTesting(phase == .resting)
                .accessibilityHidden(phase != .resting)

                DrawerSpeakerJoinSeal(side: side)
                    .frame(width: overlap + 2, height: Layout.drawerPanelHeight)
                    .offset(x: left ? width - overlap - 1 : -1)
                    .allowsHitTesting(false)
            }
            SideSpeakerRack(
                side: side,
                expanded: expanded && phase == .resting,
                meter: viewModel.meter,
                panelLabel: left ? "Voice Panel" : "Clips and Hotkey Panel",
                toggleAction: toggle
            )
            .frame(width: width, height: Layout.drawerPanelHeight)
        }
        .frame(width: width, height: Layout.drawerPanelHeight, alignment: .topLeading)
        .offset(x: phase == .resting ? 0 : (left ? delta : -delta))
        .task(id: phase) {
            switch phase {
            case .resting:
                break
            case .opening:
                await Task.yield()
                guard !Task.isCancelled else { return }
                withAnimation(motion) { phase = .resting }
            case .closing:
                // A second click cancels this task and reverses the slide.
                do { try await Task.sleep(for: .seconds(Layout.drawerAnimationDuration)) }
                catch { return }
                guard !Task.isCancelled else { return }
                phase = .resting
                viewModel.setDrawerExpanded(side, false)
            }
        }
    }

    private func toggle() {
        if reduceMotion || phase == .opening {
            phase = .resting
            viewModel.setDrawerExpanded(side, !expanded)
        } else if expanded {
            withAnimation(motion) { phase = phase == .closing ? .resting : .closing }
        } else {
            phase = .opening
            viewModel.setDrawerExpanded(side, true)
        }
    }
}

struct GallaxyTTSWidgetView: View {
    @ObservedObject var viewModel: GallaxyTTSWidgetViewModel
    private typealias Layout = GallaxyTTSWidgetViewModel

    var body: some View {
        GeometryReader { geometry in
            let width = viewModel.widgetWidth
            let mainX = Layout.sideSpeakerWidth - Layout.interSectionOverlap
                + (viewModel.leftDrawerExpanded ? Layout.drawerWidthDelta : 0)
            ZStack(alignment: .leading) {
                DrawerWing(viewModel: viewModel, side: .left)
                DrawerWing(viewModel: viewModel, side: .right)
                    .offset(x: width - Layout.sideSpeakerWidth)
                mainDeck.offset(x: mainX)
            }
            .frame(width: width, height: Layout.widgetHeight, alignment: .leading)
            .scaleEffect(widgetScale(for: geometry.size))
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .overlay(WindowResizeOverlay())
        .ignoresSafeArea()
    }

    private var mainDeck: some View {
        ZStack {
            RetroShell()

            VStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(GallaxyBrand.pageBackground)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(GallaxyBrand.borderSubtle, lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.75), radius: 4, x: 0, y: 2)

                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Circle()
                                .fill(viewModel.status == "Ready" ? Color(red: 0.57, green: 0.80, blue: 0.59) : GallaxyBrand.brandMaroonReadable)
                                .frame(width: 6, height: 6)
                            Text(viewModel.activityLabel)
                                .foregroundStyle(GallaxyBrand.textMain)
                            Spacer()
                            Text("KOKORO 82M")
                                .foregroundStyle(GallaxyBrand.textMuted)
                        }
                        .font(GallaxyBrand.displayFont(size: 11, weight: .bold))
                        .padding(.horizontal, 4)

                        Group {
                            if !viewModel.caption.isEmpty {
                                SpeechCaptionView(text: viewModel.caption)
                            } else if viewModel.consoleLines.isEmpty {
                                WelcomeDisplay(shortcut: viewModel.shortcutLabel)
                            } else {
                                TerminalConsoleView(
                                    lines: viewModel.consoleLines,
                                    active: viewModel.isSpeaking,
                                    paused: viewModel.isPaused
                                )
                            }
                        }
                        .frame(height: 196)
                        .overlay(WindowDragSurface())
                        .help("Drag to move the widget")
                    }
                    .padding(10)
                }
                .frame(minWidth: 230, minHeight: 236)

                GallaxyGlassContainer(spacing: 12) {
                    HStack(alignment: .center, spacing: 12) {
                        GallaxyPlayButton(action: viewModel.play)

                        GallaxyStopButton(
                            active: viewModel.isPaused,
                            canPause: viewModel.status == "Speaking",
                            action: viewModel.stop
                        )

                        GallaxySpeedControl(
                            value: Binding(
                                get: { viewModel.speed },
                                set: { newValue in
                                    viewModel.speed = newValue
                                    viewModel.commitSpeed()
                                }
                            ),
                            range: 0.75...1.6
                        )
                        .frame(minWidth: 124, maxWidth: 190)

                        Text(String(format: "%.2fx", viewModel.speed))
                            .font(GallaxyBrand.displayFont(size: 10, weight: .semibold))
                            .foregroundStyle(GallaxyBrand.textMuted)
                            .frame(width: 44, alignment: .trailing)

                        GallaxyPinButton(
                            active: viewModel.isPinned,
                            action: { viewModel.setPinned(!viewModel.isPinned) }
                        )
                        .help(viewModel.isPinned ? "Unpin widget" : "Pin widget above other windows")
                    }
                }
                .padding(.top, 2)
            }
            .padding(14)
        }
        .frame(width: GallaxyTTSWidgetViewModel.mainDeckWidth, height: 330)
    }

    private func widgetScale(for size: CGSize) -> CGFloat {
        let widthScale = size.width / max(1, viewModel.widgetWidth)
        let heightScale = size.height / GallaxyTTSWidgetViewModel.widgetHeight
        return Layout.clampedWidgetScale(min(widthScale, heightScale))
    }
}
