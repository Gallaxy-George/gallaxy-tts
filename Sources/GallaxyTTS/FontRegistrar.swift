import CoreText
import Foundation

enum FontRegistrar {
    static func registerBundledFonts() {
        guard let fonts = Bundle.main.resourceURL?.appendingPathComponent("Fonts") else { return }
        for name in ["Audiowide-Regular", "Oxanium-Bold", "Oxanium-SemiBold", "Rubik-Medium", "Rubik-SemiBold"] {
            let url = fonts.appendingPathComponent(name + ".ttf")
            var error: Unmanaged<CFError>?
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error)
            if let error {
                NSLog("Gallaxy TTS font registration skipped \(url.lastPathComponent): \(error.takeRetainedValue().localizedDescription)")
            }
        }
    }
}
