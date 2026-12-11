import AppKit
import Carbon
import QuartzCore
import SwiftUI

struct TerminalConsoleView: View {
    let lines: [String]
    let active: Bool
    let paused: Bool

    var body: some View {
        let displayLines = lines.filter { $0 != "GALLAXY TTS CONSOLE" }

        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 6)
                .fill(
                    LinearGradient(
                        colors: [
                            GallaxyBrand.panelSurface,
                            GallaxyBrand.brandMaroon.opacity(0.12),
                            GallaxyBrand.pageBackground.opacity(0.90)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(borderColor, lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 5) {
                ForEach(Array(displayLines.enumerated()), id: \.offset) { index, line in
                    Text(line)
                        .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(foregroundColor(for: index))
                        .lineLimit(index == displayLines.count - 1 ? 3 : 1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(10)
        }
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var borderColor: Color {
        if paused {
            return GallaxyBrand.textMuted.opacity(0.28)
        }
        return active ? GallaxyBrand.brandMaroonReadable.opacity(0.42) : GallaxyBrand.borderSubtle
    }

    private func foregroundColor(for index: Int) -> Color {
        if paused {
            return GallaxyBrand.textMuted
        }
        return active ? GallaxyBrand.textMain.opacity(0.86) : GallaxyBrand.textMuted
    }
}

struct WelcomeDisplay: View {
    let shortcut: String

    var body: some View {
        VStack(spacing: 18) {
            Text("Gallaxy TTS")
                .font(GallaxyBrand.brandFont(size: 25))
                .foregroundStyle(GallaxyBrand.textMain)
            VStack(spacing: 10) {
                instruction("Read selected text", shortcut)
                instruction("Paste and speak", "Command + V")
            }
            .frame(maxWidth: 298)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(GallaxyBrand.panelSurface, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(GallaxyBrand.borderSubtle))
    }

    private func instruction(_ title: String, _ keys: String) -> some View {
        HStack {
            Text(title)
                .font(GallaxyBrand.bodyFont(size: 14, weight: .medium))
                .foregroundStyle(GallaxyBrand.textMain.opacity(0.85))
            Spacer()
            Text(keys)
                .font(GallaxyBrand.displayFont(size: 13, weight: .semibold))
                .foregroundStyle(GallaxyBrand.textMain)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .frame(width: 128, height: 26)
                .background(GallaxyBrand.brandMaroon.opacity(0.34), in: RoundedRectangle(cornerRadius: 5))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(GallaxyBrand.brandMaroonReadable.opacity(0.6)))
        }
    }
}
