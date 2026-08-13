//
//  Models.swift
//  TimesTableRacer
//
//  SwiftData models. Everything is stored locally on-device — the app makes
//  zero network calls and collects no data (App Store Kids category,
//  privacy label "Data Not Collected").
//

import Foundation
import SwiftData

@Model
final class PlayerProfile {
    @Attribute(.unique) var id: UUID
    var name: String
    var avatar: String
    var createdAt: Date

    /// Spendable balance.
    var tokens: Int
    /// Total ever earned — drives the Token Tycoon badge and parent stats.
    var lifetimeTokens: Int

    var ownedAvatars: [String]
    var ownedThemeIDs: [String]
    var ownedConfettiIDs: [String]
    var selectedThemeID: String
    var selectedConfettiID: String

    /// Indices into `JokeBank.all`.
    var collectedJokeIDs: [Int]
    var earnedBadgeIDs: [String]

    /// Every local day ("yyyy-MM-dd") with at least one completed run —
    /// feeds the streak calendar and daily bonus.
    var playedDayKeys: [String]

    @Relationship(deleteRule: .cascade, inverse: \RunRecord.profile)
    var runs: [RunRecord]

    @Relationship(deleteRule: .cascade, inverse: \FactAttempt.profile)
    var attempts: [FactAttempt]

    init(name: String, avatar: String) {
        self.id = UUID()
        self.name = name
        self.avatar = avatar
        self.createdAt = .now
        self.tokens = 0
        self.lifetimeTokens = 0
        self.ownedAvatars = [avatar]
        self.ownedThemeIDs = [GridThemeCatalog.defaultThemeID]
        self.ownedConfettiIDs = [ConfettiCatalog.defaultStyleID]
        self.selectedThemeID = GridThemeCatalog.defaultThemeID
        self.selectedConfettiID = ConfettiCatalog.defaultStyleID
        self.collectedJokeIDs = []
        self.earnedBadgeIDs = []
        self.playedDayKeys = []
        self.runs = []
        self.attempts = []
    }
}

@Model
final class RunRecord {
    @Attribute(.unique) var id: UUID
    var date: Date
    var modeRaw: String
    /// Stable identity for personal bests, e.g. "gridSprint-12".
    var modeKey: String
    var gridSize: Int
    var table: Int
    /// Daily Race day this run belongs to, if any.
    var dayKey: String?

    /// Final clock including penalties.
    var totalSeconds: TimeInterval
    var penaltySeconds: TimeInterval
    var firstTryCount: Int
    var totalCount: Int
    var bestStreak: Int
    var tokensEarned: Int
    var wasPersonalBest: Bool

    var profile: PlayerProfile?

    init(result: RunResult, tokensEarned: Int, wasPersonalBest: Bool) {
        self.id = UUID()
        self.date = result.date
        self.modeRaw = result.config.mode.rawValue
        self.modeKey = result.config.modeKey
        self.gridSize = result.config.gridSize
        self.table = result.config.table
        self.dayKey = result.config.dayKey
        self.totalSeconds = result.totalSeconds
        self.penaltySeconds = result.penaltySeconds
        self.firstTryCount = result.firstTryCount
        self.totalCount = result.totalCount
        self.bestStreak = result.bestStreak
        self.tokensEarned = tokensEarned
        self.wasPersonalBest = wasPersonalBest
    }

    var mode: GameMode { GameMode(rawValue: modeRaw) ?? .gridSprint }
    var accuracy: Double {
        totalCount == 0 ? 0 : Double(firstTryCount) / Double(totalCount)
    }
    var displayName: String {
        GameConfig(mode: mode, gridSize: gridSize, table: table, dayKey: dayKey).displayName
    }
}

@Model
final class FactAttempt {
    var a: Int
    var b: Int
    var date: Date
    /// Thinking time in seconds until the cell resolved.
    var seconds: TimeInterval
    /// Correct first try (no misses).
    var firstTry: Bool
    /// Answer had to be revealed after two misses — flagged for review.
    var revealed: Bool
    var modeRaw: String

    var profile: PlayerProfile?

    init(outcome: FactOutcome, date: Date, mode: GameMode) {
        self.a = outcome.fact.a
        self.b = outcome.fact.b
        self.date = date
        self.seconds = outcome.seconds
        self.firstTry = outcome.firstTry
        self.revealed = outcome.revealed
        self.modeRaw = mode.rawValue
    }

    var fact: Fact { Fact(a: a, b: b) }

    var asSample: AttemptSample {
        AttemptSample(fact: fact, date: date, seconds: seconds,
                      firstTry: firstTry, revealed: revealed)
    }
}
