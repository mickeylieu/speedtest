//
//  GameConfig.swift
//  TimesTableRacer
//

import Foundation

enum GameMode: String, Codable, CaseIterable, Identifiable {
    case gridSprint
    case singleTable
    case trickyTwelve
    case dailyRace

    var id: String { rawValue }

    var title: String {
        switch self {
        case .gridSprint: return "Grid Sprint"
        case .singleTable: return "Table Sprint"
        case .trickyTwelve: return "Tricky Twelve"
        case .dailyRace: return "Daily Race"
        }
    }

    var emoji: String {
        switch self {
        case .gridSprint: return "🏁"
        case .singleTable: return "🚀"
        case .trickyTwelve: return "🦖"
        case .dailyRace: return "📅"
        }
    }

    var blurb: String {
        switch self {
        case .gridSprint: return "The full shuffled grid. Beat your best time!"
        case .singleTable: return "One table, twelve answers, super quick."
        case .trickyTwelve: return "Boss round: your 12 trickiest facts."
        case .dailyRace: return "Same grid for the whole family today. Race!"
        }
    }
}

/// Everything needed to start (and later identify) a run.
struct GameConfig: Codable, Hashable {
    var mode: GameMode
    /// Grid Sprint: 6, 10 or 12. Daily Race is always 10.
    var gridSize: Int
    /// Single Table Sprint: which table (1–12).
    var table: Int
    /// Daily Race: the day this run belongs to.
    var dayKey: String?

    static func gridSprint(size: Int) -> GameConfig {
        GameConfig(mode: .gridSprint, gridSize: size, table: 0, dayKey: nil)
    }

    static func singleTable(_ table: Int) -> GameConfig {
        GameConfig(mode: .singleTable, gridSize: 12, table: table, dayKey: nil)
    }

    static func trickyTwelve() -> GameConfig {
        GameConfig(mode: .trickyTwelve, gridSize: 0, table: 0, dayKey: nil)
    }

    static let dailyRaceSize = 10

    static func dailyRace(dayKey: String = DayKey.from()) -> GameConfig {
        GameConfig(mode: .dailyRace, gridSize: dailyRaceSize, table: 0, dayKey: dayKey)
    }

    /// Personal bests are tracked per mode key, so a 6×6 sprint never
    /// competes with a 12×12 one, nor the 3s table with the 7s.
    var modeKey: String {
        switch mode {
        case .gridSprint: return "gridSprint-\(gridSize)"
        case .singleTable: return "singleTable-\(table)"
        case .trickyTwelve: return "trickyTwelve"
        case .dailyRace: return "dailyRace-\(gridSize)"
        }
    }

    var displayName: String {
        switch mode {
        case .gridSprint: return "Grid Sprint \(gridSize)×\(gridSize)"
        case .singleTable: return "\(table)s Table Sprint"
        case .trickyTwelve: return "Tricky Twelve"
        case .dailyRace: return "Daily Race"
        }
    }
}
