import Foundation
import CoreText

enum FontRegistrar {
    static func register() {
        let fontNames = ["Amiri-Regular", "Amiri-Bold", "ReemKufi"]
        for name in fontNames {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "Fonts") else {
                NSLog("PrayerScreen: bundled font not found: \(name).ttf")
                continue
            }
            var error: Unmanaged<CFError>?
            let registered = CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error)
            if !registered, let error {
                NSLog("PrayerScreen: could not register font \(name): \(error.takeRetainedValue())")
            }
        }
    }
}
