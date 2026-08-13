//
//  FontLoader.swift
//  TimesTableRacer
//
//  Registers the bundled Fredoka/Nunito variable fonts at launch. Runtime
//  registration (instead of UIAppFonts) keeps the generated Info.plist
//  simple; if a font is missing the UI falls back to the rounded system
//  design (see AppFont).
//

import CoreText
import Foundation

enum FontLoader {
    static func registerAll() {
        for name in ["Fredoka", "Nunito"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else {
                assertionFailure("Missing bundled font \(name).ttf")
                continue
            }
            // Errors (e.g. already registered) are non-fatal by design.
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}
