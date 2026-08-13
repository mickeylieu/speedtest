//
//  Theme.swift
//  TimesTableRacer
//
//  The visual identity, ported straight from the Times Table Maker
//  worksheet app: sunny palette, Fredoka + Nunito, candy buttons with
//  hard offset shadows, and the rainbow strip.
//

import CoreText
import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// The worksheet app's palette.
enum Palette {
    static let bg = Color(hex: 0xFDF6EC)
    static let sky = Color(hex: 0x7EC8F2)
    static let sun = Color(hex: 0xFFD34E)
    static let bubblegum = Color(hex: 0xFF8FB1)
    static let mint = Color(hex: 0x7FDCA4)
    static let grape = Color(hex: 0xC3A6FF)
    static let ink = Color(hex: 0x4A3B5C)
    static let inkSoft = Color(hex: 0x8A7FA0)
    static let headerFill = Color(hex: 0xFFF1BF)
    static let paperLine = Color(hex: 0xD9D2E6)
    static let punch = Color(hex: 0x8A5CF6)

    static let rainbow: [Color] = [bubblegum, sun, mint, sky, grape]
}

// MARK: - Fonts

/// Fredoka and Nunito ship as bundled variable fonts (see FontLoader).
/// Both helpers fall back to the rounded system design if registration
/// ever fails, so the app never renders in Times New Roman.
enum AppFont {
    static func fredoka(_ size: CGFloat, weight: CGFloat = 600) -> Font {
        variableFont(family: "Fredoka", size: size, weight: weight,
                     fallback: .system(size: size, weight: .semibold, design: .rounded))
    }

    static func nunito(_ size: CGFloat, weight: CGFloat = 700) -> Font {
        variableFont(family: "Nunito", size: size, weight: weight,
                     fallback: .system(size: size, weight: .bold, design: .rounded))
    }

    private static func variableFont(family: String, size: CGFloat,
                                     weight: CGFloat, fallback: Font) -> Font {
        guard UIFont.familyNames.contains(family) else { return fallback }
        let variationKey = UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String)
        let descriptor = UIFontDescriptor(fontAttributes: [
            .family: family,
            variationKey: [wghtAxisID: weight],
        ])
        return Font(UIFont(descriptor: descriptor, size: size))
    }

    /// OpenType 'wght' axis tag as a number ('w','g','h','t').
    private static let wghtAxisID = 0x77676874
}

// MARK: - Reusable chrome

/// The worksheet app's candy button: pill, thick ink border, hard shadow
/// that squashes on press.
struct CandyButtonStyle: ButtonStyle {
    var fill: Color = Palette.sun
    var textColor: Color = Palette.ink
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFont.fredoka(compact ? 15 : 17, weight: 600))
            .foregroundStyle(textColor)
            .padding(.horizontal, compact ? 16 : 22)
            .padding(.vertical, compact ? 9 : 13)
            .frame(maxWidth: compact ? nil : .infinity)
            .background(
                Capsule()
                    .fill(fill)
                    .overlay(Capsule().strokeBorder(Palette.ink, lineWidth: 3))
            )
            .background(
                Capsule()
                    .fill(Palette.ink.opacity(0.9))
                    .offset(y: configuration.isPressed ? 2 : 5)
            )
            .offset(y: configuration.isPressed ? 3 : 0)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

/// White card with ink border and hard offset shadow, like the sidebar
/// and worksheet paper.
struct InkCard: ViewModifier {
    var fill: Color = .white
    var cornerRadius: CGFloat = 26

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(fill)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(Palette.ink, lineWidth: 3)
                    )
                    .background(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(Palette.ink.opacity(0.18))
                            .offset(x: 6, y: 6)
                    )
            )
    }
}

extension View {
    func inkCard(fill: Color = .white, cornerRadius: CGFloat = 26) -> some View {
        modifier(InkCard(fill: fill, cornerRadius: cornerRadius))
    }
}

/// The five-colour strip from the top of every worksheet.
struct RainbowStrip: View {
    var height: CGFloat = 6

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<5, id: \.self) { i in
                Palette.rainbow[i]
            }
        }
        .frame(height: height)
    }
}

/// The app-wide warm background with faint floating doodles.
struct SunnyBackground: View {
    var body: some View {
        ZStack {
            Palette.bg.ignoresSafeArea()
            GeometryReader { geo in
                ZStack {
                    Circle().fill(Palette.sky.opacity(0.22))
                        .frame(width: geo.size.width * 0.7)
                        .position(x: geo.size.width * 0.1, y: geo.size.height * 0.05)
                    Circle().fill(Palette.bubblegum.opacity(0.18))
                        .frame(width: geo.size.width * 0.6)
                        .position(x: geo.size.width * 0.95, y: geo.size.height * 0.12)
                    Circle().fill(Palette.mint.opacity(0.18))
                        .frame(width: geo.size.width * 0.6)
                        .position(x: geo.size.width * 0.85, y: geo.size.height * 0.92)
                }
                .blur(radius: 60)
            }
            .ignoresSafeArea()
        }
    }
}
