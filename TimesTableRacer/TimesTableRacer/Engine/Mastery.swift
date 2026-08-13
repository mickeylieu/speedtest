//
//  Mastery.swift
//  TimesTableRacer
//
//  Pure functions that turn raw per-fact attempt history into mastery
//  verdicts, heatmap speeds and the Tricky Twelve selection.
//

import Foundation

/// A single historical attempt at one fact — the engine-side mirror of the
/// persisted `FactAttempt`, kept framework-free so it is unit-testable and
/// portable.
struct AttemptSample {
    let fact: Fact
    let date: Date
    let seconds: TimeInterval
    let firstTry: Bool
    let revealed: Bool
}

struct FactStats {
    let fact: Fact
    let attemptCount: Int
    /// Median response time over the recent window (nil if never attempted).
    let medianSeconds: TimeInterval?
    /// First-try accuracy over the recent window.
    let accuracy: Double
    let mastered: Bool
    /// The most recent attempt ended in a reveal — flagged for review.
    let needsReview: Bool
}

enum MasteryCalculator {
    static func median(_ values: [TimeInterval]) -> TimeInterval? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let mid = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return (sorted[mid - 1] + sorted[mid]) / 2
        }
        return sorted[mid]
    }

    /// Stats for one fact from its full attempt history (any order).
    static func stats(for fact: Fact, attempts: [AttemptSample]) -> FactStats {
        let history = attempts
            .filter { $0.fact == fact }
            .sorted { $0.date < $1.date }
        let window = Array(history.suffix(RewardRules.masteryWindow))
        guard !window.isEmpty else {
            return FactStats(fact: fact, attemptCount: 0, medianSeconds: nil,
                             accuracy: 0, mastered: false, needsReview: false)
        }
        let med = median(window.map(\.seconds))
        let accuracy = Double(window.filter(\.firstTry).count) / Double(window.count)
        let mastered = (med ?? .infinity) < RewardRules.masterySeconds
            && accuracy >= RewardRules.masteryAccuracy
        return FactStats(
            fact: fact,
            attemptCount: history.count,
            medianSeconds: med,
            accuracy: accuracy,
            mastered: mastered,
            needsReview: history.last?.revealed ?? false
        )
    }

    /// Stats for every fact that appears in `attempts`, keyed by fact.
    static func allStats(attempts: [AttemptSample]) -> [Fact: FactStats] {
        var byFact: [Fact: [AttemptSample]] = [:]
        for attempt in attempts {
            byFact[attempt.fact, default: []].append(attempt)
        }
        var out: [Fact: FactStats] = [:]
        for (fact, list) in byFact {
            out[fact] = stats(for: fact, attempts: list)
        }
        return out
    }

    /// True when every fact `table × 1...12` is mastered.
    static func tableMastered(_ table: Int, stats: [Fact: FactStats]) -> Bool {
        (1...12).allSatisfy { stats[Fact(a: table, b: $0)]?.mastered == true }
    }

    static func masteredCount(table: Int, stats: [Fact: FactStats]) -> Int {
        (1...12).filter { stats[Fact(a: table, b: $0)]?.mastered == true }.count
    }

    /// The adaptive boss round: the player's 12 slowest / least accurate
    /// facts. Facts whose last attempt ended in a reveal always lead the
    /// pack; the rest are ranked by a slowness score. Padded with the
    /// classic tricky zone when history is thin.
    static func trickyTwelve(attempts: [AttemptSample]) -> [Fact] {
        let stats = allStats(attempts: attempts)
        let ranked = stats.values.sorted { lhs, rhs in
            if lhs.needsReview != rhs.needsReview { return lhs.needsReview }
            return slownessScore(lhs) > slownessScore(rhs)
        }
        var picks = ranked.prefix(12).map(\.fact)
        var fillers = GridPlan.classicTrickyFacts
        while picks.count < 12, !fillers.isEmpty {
            let filler = fillers.removeFirst()
            if !picks.contains(filler) {
                picks.append(filler)
            }
        }
        return Array(picks.prefix(12))
    }

    /// Higher = trickier. Blends median speed with first-try inaccuracy.
    private static func slownessScore(_ stats: FactStats) -> Double {
        (stats.medianSeconds ?? 0) + 8.0 * (1.0 - stats.accuracy)
    }
}
