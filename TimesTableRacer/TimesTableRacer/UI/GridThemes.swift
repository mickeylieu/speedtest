//
//  GridThemes.swift
//  TimesTableRacer
//
//  Purchasable looks for the race board. "Sunny" is the free default and
//  matches the worksheet app exactly.
//

import SwiftUI

struct GridTheme: Identifiable {
    let id: String
    let name: String
    let emoji: String

    /// Board card background.
    let board: Color
    /// Unanswered cell fill.
    let cellPending: Color
    /// Correctly answered cell fill.
    let cellCorrect: Color
    /// Revealed-after-two-misses cell fill.
    let cellRevealed: Color
    /// Header row/column fill (the × factors).
    let headerFill: Color
    /// Cell borders.
    let line: Color
    /// Text on cells/headers.
    let ink: Color
    /// Text on correct cells.
    let inkCorrect: Color
    /// True = pending cells cycle through the palette by column (Rainbow).
    let rainbowCells: Bool
}

enum GridThemeCatalog {
    static let defaultThemeID = "sunny"

    static let all: [GridTheme] = [
        GridTheme(
            id: "sunny", name: "Sunny", emoji: "🌻",
            board: .white,
            cellPending: Color(hex: 0xFBF7FF),
            cellCorrect: Color(hex: 0x7FDCA4),
            cellRevealed: Color(hex: 0xC3A6FF),
            headerFill: Color(hex: 0xFFF1BF),
            line: Color(hex: 0xD9D2E6),
            ink: Color(hex: 0x4A3B5C),
            inkCorrect: Color(hex: 0x2C5540),
            rainbowCells: false
        ),
        GridTheme(
            id: "candy", name: "Candy", emoji: "🍭",
            board: Color(hex: 0xFFF0F5),
            cellPending: Color(hex: 0xFFE3EC),
            cellCorrect: Color(hex: 0xFF8FB1),
            cellRevealed: Color(hex: 0xC3A6FF),
            headerFill: Color(hex: 0xFFD1DF),
            line: Color(hex: 0xF2B8CB),
            ink: Color(hex: 0x8A3B5C),
            inkCorrect: Color(hex: 0x5C1F35),
            rainbowCells: false
        ),
        GridTheme(
            id: "space", name: "Space", emoji: "🪐",
            board: Color(hex: 0x1C1837),
            cellPending: Color(hex: 0x2C2650),
            cellCorrect: Color(hex: 0x39C7A5),
            cellRevealed: Color(hex: 0x8A5CF6),
            headerFill: Color(hex: 0x3A3168),
            line: Color(hex: 0x4A4180),
            ink: Color(hex: 0xEAE6FF),
            inkCorrect: Color(hex: 0x0A2A22),
            rainbowCells: false
        ),
        GridTheme(
            id: "chalkboard", name: "Chalkboard", emoji: "🧑‍🏫",
            board: Color(hex: 0x2F4A3C),
            cellPending: Color(hex: 0x3B5A4A),
            cellCorrect: Color(hex: 0xF7EFC6),
            cellRevealed: Color(hex: 0xD9A66C),
            headerFill: Color(hex: 0x27402F),
            line: Color(hex: 0x577A66),
            ink: Color(hex: 0xF2F7EF),
            inkCorrect: Color(hex: 0x3A4A2C),
            rainbowCells: false
        ),
        GridTheme(
            id: "rainbow", name: "Rainbow", emoji: "🌈",
            board: .white,
            cellPending: Color(hex: 0xFBF7FF),
            cellCorrect: Color(hex: 0x7FDCA4),
            cellRevealed: Color(hex: 0xC3A6FF),
            headerFill: Color(hex: 0xFFF1BF),
            line: Color(hex: 0xD9D2E6),
            ink: Color(hex: 0x4A3B5C),
            inkCorrect: Color(hex: 0x2C5540),
            rainbowCells: true
        ),
    ]

    /// Pastel cycle used by the Rainbow theme's pending cells.
    static let rainbowCycle: [Color] = [
        Color(hex: 0xFFE0EA), Color(hex: 0xFFF1BF), Color(hex: 0xDCF5E6),
        Color(hex: 0xDCEEFB), Color(hex: 0xEBE2FF),
    ]

    static func theme(id: String) -> GridTheme {
        all.first { $0.id == id } ?? all[0]
    }
}
