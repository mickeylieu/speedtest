//
//  ShopCatalog.swift
//  TimesTableRacer
//
//  Everything tokens can buy. Earning should feel constant, spending
//  should feel fun — prices are tuned so a good 10×10 run (~100 tokens
//  with streaks) buys something meaningful.
//

import Foundation

/// The mascot emoji set, ported from the worksheet app's sheet tabs.
enum Mascots {
    static let all = [
        "⭐", "🚀", "🦄", "🌈", "🍭", "🐸", "🦊", "🐝", "🍉", "🎈",
        "🐙", "🦖", "🐢", "🍩", "🌻", "🤖", "🐬", "🍓", "🪐", "🐧",
    ]

    /// Free choices when creating a profile; the rest are shop unlocks.
    static let starters = ["⭐", "🚀", "🦄", "🐸", "🦊", "🐢"]
}

enum ConfettiCatalog {
    struct Style: Identifiable {
        let id: String
        let name: String
        let emoji: String
        /// Emoji pieces to rain down; empty means classic palette rectangles.
        let pieces: [String]
    }

    static let defaultStyleID = "classic"

    static let all: [Style] = [
        Style(id: "classic", name: "Classic", emoji: "🎊", pieces: []),
        Style(id: "stars", name: "Star Shower", emoji: "⭐", pieces: ["⭐", "🌟", "✨"]),
        Style(id: "hearts", name: "Heart Storm", emoji: "💖", pieces: ["💖", "💜", "💛", "💚", "💙"]),
        Style(id: "party", name: "Party Zoo", emoji: "🦄", pieces: ["🦄", "🐸", "🦊", "🐙", "🦖"]),
    ]

    static func style(id: String) -> Style {
        all.first { $0.id == id } ?? all[0]
    }
}

enum ShopItemKind: String {
    case avatar
    case theme
    case confetti
    case jokePack
}

struct ShopItem: Identifiable {
    let id: String
    let kind: ShopItemKind
    let name: String
    let emoji: String
    let price: Int
    let detail: String
}

enum ShopCatalog {
    static let avatarPrice = 50
    static let themePrice = 150
    static let confettiPrice = 100
    static let jokePackPrice = 30
    /// How many joke cards a Joke Pack reveals at once.
    static let jokePackSize = 3

    static var avatars: [ShopItem] {
        Mascots.all.map { emoji in
            ShopItem(id: "avatar-\(emoji)", kind: .avatar, name: "Mascot",
                     emoji: emoji, price: avatarPrice,
                     detail: "A new racing buddy for your profile.")
        }
    }

    static var themes: [ShopItem] {
        GridThemeCatalog.all
            .filter { $0.id != GridThemeCatalog.defaultThemeID }
            .map { theme in
                ShopItem(id: "theme-\(theme.id)", kind: .theme, name: theme.name,
                         emoji: theme.emoji, price: themePrice,
                         detail: "A whole new look for the race grid.")
            }
    }

    static var confetti: [ShopItem] {
        ConfettiCatalog.all
            .filter { $0.id != ConfettiCatalog.defaultStyleID }
            .map { style in
                ShopItem(id: "confetti-\(style.id)", kind: .confetti, name: style.name,
                         emoji: style.emoji, price: confettiPrice,
                         detail: "New confetti for your celebrations.")
            }
    }

    static var jokePack: ShopItem {
        ShopItem(id: "joke-pack", kind: .jokePack, name: "Joke Pack",
                 emoji: "🃏", price: jokePackPrice,
                 detail: "Instantly reveal \(jokePackSize) new joke cards.")
    }
}
