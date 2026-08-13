//
//  RewardRules.swift
//  TimesTableRacer
//
//  All the tuning numbers for scoring, penalties, streaks and tokens live
//  here so game feel can be tweaked in one place.
//

import Foundation

enum RewardRules {
    /// Seconds added to the clock for a wrong answer. Two misses on one
    /// cell therefore cost +4s in total before the answer is revealed.
    static let wrongPenaltySeconds: TimeInterval = 2

    /// Misses on a single cell before the answer is revealed and the fact
    /// is marked for review.
    static let missesBeforeReveal = 2

    /// A correct answer within this many seconds counts as "fast" for the
    /// hot-streak flame.
    static let fastAnswerSeconds: TimeInterval = 4

    /// Consecutive fast correct answers needed to be "On fire!".
    static let fireStreak = 5

    /// Answering while on fire earns double tokens.
    static let tokensPerCorrect = 1
    static let tokensPerCorrectOnFire = 2

    static let newPersonalBestBonus = 25
    static let perfectAccuracyBonus = 15
    /// Awarded once per calendar day, on the first completed run.
    static let dailyStreakBonus = 10
    static let newBadgeBonus = 10

    /// A fact is mastered when its median response time over the last
    /// `masteryWindow` attempts is under `masterySeconds` with at least
    /// `masteryAccuracy` first-try accuracy.
    static let masteryWindow = 10
    static let masterySeconds: TimeInterval = 3
    static let masteryAccuracy = 0.9
}

struct Badge: Identifiable, Equatable {
    let id: String
    let name: String
    let emoji: String
    let detail: String
}

enum BadgeCatalog {
    static let all: [Badge] = {
        var badges: [Badge] = [
            Badge(id: "first-lap", name: "First Lap", emoji: "🏁", detail: "Finish your first race"),
            Badge(id: "under-3", name: "Under 3 Minutes", emoji: "⚡️", detail: "Finish a 12×12 Grid Sprint in under 3 minutes"),
            Badge(id: "perfect-grid", name: "Perfect Grid", emoji: "💯", detail: "100% accuracy on a Grid Sprint"),
            Badge(id: "on-fire", name: "On Fire!", emoji: "🔥", detail: "Get a hot streak of 5 fast answers"),
            Badge(id: "streak-3", name: "3-Day Streak", emoji: "🗓️", detail: "Play three days in a row"),
            Badge(id: "streak-7", name: "7-Day Streak", emoji: "🌟", detail: "Play seven days in a row"),
            Badge(id: "daily-racer", name: "Daily Racer", emoji: "🏎️", detail: "Finish a Daily Race"),
            Badge(id: "boss-beaten", name: "Boss Beaten", emoji: "🦖", detail: "Finish a Tricky Twelve round"),
            Badge(id: "joker-25", name: "Joke Collector", emoji: "😂", detail: "Collect 25 joke cards"),
            Badge(id: "joker-100", name: "Comedy Star", emoji: "🎭", detail: "Collect 100 joke cards"),
            Badge(id: "tycoon-500", name: "Token Tycoon", emoji: "💰", detail: "Earn 500 tokens in total"),
        ]
        for table in 2...12 {
            badges.append(Badge(
                id: "mastered-\(table)",
                name: "Mastered the \(table)s",
                emoji: "🎓",
                detail: "Master every fact in the \(table) times table"
            ))
        }
        return badges
    }()

    static func badge(id: String) -> Badge? {
        all.first { $0.id == id }
    }
}
