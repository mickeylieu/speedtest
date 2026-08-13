//
//  GameResultRecorder.swift
//  TimesTableRacer
//
//  Takes a finished RunResult and turns it into persisted history plus the
//  fun stuff: token breakdown, personal-best detection, joke card reveal,
//  streak update and any newly earned badges.
//

import Foundation
import SwiftData

struct TokenBreakdown {
    var answers = 0
    var personalBest = 0
    var perfect = 0
    var dailyStreak = 0
    var badges = 0

    var total: Int { answers + personalBest + perfect + dailyStreak + badges }
}

struct RunSummary {
    let result: RunResult
    let isPersonalBest: Bool
    /// Best time for this mode before this run (nil on the first ever run).
    let previousBest: TimeInterval?
    let tokens: TokenBreakdown
    let revealedJoke: Joke?
    let newBadges: [Badge]
    /// Consecutive played days ending today, after this run.
    let streakLength: Int
}

@MainActor
enum GameResultRecorder {

    @discardableResult
    static func record(_ result: RunResult, for profile: PlayerProfile,
                       in context: ModelContext) -> RunSummary {
        // 1. Personal best — compared against history *before* this run.
        let previousBest = profile.runs
            .filter { $0.modeKey == result.config.modeKey }
            .map(\.totalSeconds)
            .min()
        let isPB = previousBest.map { result.totalSeconds < $0 } ?? true

        // 2. Day streak. The daily bonus fires once per calendar day.
        let today = DayKey.from(result.date)
        let firstRunToday = !profile.playedDayKeys.contains(today)
        if firstRunToday {
            profile.playedDayKeys.append(today)
        }
        let streakLength = Self.streakLength(playedDayKeys: profile.playedDayKeys,
                                             endingAt: result.date)

        // 3. Joke card — every completed run reveals a new one until all
        //    300 are collected.
        var revealedJoke: Joke?
        let uncollected = JokeBank.all.map(\.id).filter { !profile.collectedJokeIDs.contains($0) }
        if let jokeID = uncollected.randomElement() {
            profile.collectedJokeIDs.append(jokeID)
            revealedJoke = JokeBank.all[jokeID]
        }

        // 4. Token breakdown (badge bonus added below).
        var tokens = TokenBreakdown()
        tokens.answers = result.answerTokens
        if isPB { tokens.personalBest = RewardRules.newPersonalBestBonus }
        if result.isPerfect { tokens.perfect = RewardRules.perfectAccuracyBonus }
        if firstRunToday { tokens.dailyStreak = RewardRules.dailyStreakBonus }

        // 5. Persist the run and each fact's response time.
        let run = RunRecord(result: result, tokensEarned: 0, wasPersonalBest: isPB)
        context.insert(run)
        profile.runs.append(run)
        for outcome in result.outcomes {
            let attempt = FactAttempt(outcome: outcome, date: result.date,
                                      mode: result.config.mode)
            context.insert(attempt)
            profile.attempts.append(attempt)
        }

        // 6. Badges — evaluated on post-run state.
        let lifetimeBeforeBadges = profile.lifetimeTokens + tokens.total
        let newBadges = evaluateBadges(result: result, profile: profile,
                                       streakLength: streakLength,
                                       lifetimeTokens: lifetimeBeforeBadges)
        profile.earnedBadgeIDs.append(contentsOf: newBadges.map(\.id))
        tokens.badges = newBadges.count * RewardRules.newBadgeBonus

        // 7. Pay out.
        profile.tokens += tokens.total
        profile.lifetimeTokens += tokens.total
        run.tokensEarned = tokens.total

        try? context.save()

        return RunSummary(
            result: result,
            isPersonalBest: isPB,
            previousBest: previousBest,
            tokens: tokens,
            revealedJoke: revealedJoke,
            newBadges: newBadges,
            streakLength: streakLength
        )
    }

    /// Consecutive played days ending on `date`'s day.
    static func streakLength(playedDayKeys: [String], endingAt date: Date) -> Int {
        let played = Set(playedDayKeys)
        var streak = 0
        var cursor = date
        let calendar = Calendar.current
        while played.contains(DayKey.from(cursor)) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    private static func evaluateBadges(result: RunResult, profile: PlayerProfile,
                                       streakLength: Int, lifetimeTokens: Int) -> [Badge] {
        var earnedIDs: [String] = []

        func earn(_ id: String, when condition: Bool) {
            if condition && !profile.earnedBadgeIDs.contains(id) && !earnedIDs.contains(id) {
                earnedIDs.append(id)
            }
        }

        earn("first-lap", when: true)
        earn("under-3", when: result.config.modeKey == "gridSprint-12" && result.totalSeconds < 180)
        earn("perfect-grid", when: result.config.mode == .gridSprint && result.isPerfect)
        earn("on-fire", when: result.bestStreak >= RewardRules.fireStreak)
        earn("streak-3", when: streakLength >= 3)
        earn("streak-7", when: streakLength >= 7)
        earn("daily-racer", when: result.config.mode == .dailyRace)
        earn("boss-beaten", when: result.config.mode == .trickyTwelve)
        earn("joker-25", when: profile.collectedJokeIDs.count >= 25)
        earn("joker-100", when: profile.collectedJokeIDs.count >= 100)
        earn("tycoon-500", when: lifetimeTokens >= 500)

        let stats = MasteryCalculator.allStats(attempts: profile.attempts.map(\.asSample))
        for table in 2...12 {
            earn("mastered-\(table)", when: MasteryCalculator.tableMastered(table, stats: stats))
        }

        return earnedIDs.compactMap { BadgeCatalog.badge(id: $0) }
    }
}
