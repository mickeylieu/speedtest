//
//  StatsQueries.swift
//  TimesTableRacer
//
//  Read-side helpers over a profile's history. Data volumes are tiny (a
//  keen kid produces a few hundred runs a year), so these operate on the
//  in-memory relationship arrays rather than fetch descriptors.
//

import Foundation

struct WeeklyBest: Identifiable {
    let weekStart: Date
    let bestSeconds: TimeInterval
    var id: Date { weekStart }
}

struct LeaderboardEntry: Identifiable {
    let profile: PlayerProfile
    let run: RunRecord
    var id: UUID { profile.id }
}

enum StatsQueries {

    static func samples(for profile: PlayerProfile) -> [AttemptSample] {
        profile.attempts.map(\.asSample)
    }

    static func factStats(for profile: PlayerProfile) -> [Fact: FactStats] {
        MasteryCalculator.allStats(attempts: samples(for: profile))
    }

    static func bestRun(for profile: PlayerProfile, modeKey: String) -> RunRecord? {
        profile.runs
            .filter { $0.modeKey == modeKey }
            .min { $0.totalSeconds < $1.totalSeconds }
    }

    /// Best time per calendar week for one mode — the "you're getting
    /// faster!" chart.
    static func weeklyBests(for profile: PlayerProfile, modeKey: String) -> [WeeklyBest] {
        let calendar = Calendar.current
        let runs = profile.runs.filter { $0.modeKey == modeKey }
        var byWeek: [Date: TimeInterval] = [:]
        for run in runs {
            guard let week = calendar.dateInterval(of: .weekOfYear, for: run.date)?.start else { continue }
            byWeek[week] = min(byWeek[week] ?? .infinity, run.totalSeconds)
        }
        return byWeek
            .map { WeeklyBest(weekStart: $0.key, bestSeconds: $0.value) }
            .sorted { $0.weekStart < $1.weekStart }
    }

    /// Mode keys this profile has actually raced, most recent first.
    static func racedModeKeys(for profile: PlayerProfile) -> [String] {
        var seen: Set<String> = []
        var keys: [String] = []
        for run in profile.runs.sorted(by: { $0.date > $1.date }) {
            if seen.insert(run.modeKey).inserted {
                keys.append(run.modeKey)
            }
        }
        return keys
    }

    // MARK: - Family leaderboards (entirely on-device)

    /// Each profile's best run for a mode, fastest first.
    static func leaderboard(profiles: [PlayerProfile], modeKey: String) -> [LeaderboardEntry] {
        profiles
            .compactMap { profile in
                bestRun(for: profile, modeKey: modeKey).map { LeaderboardEntry(profile: profile, run: $0) }
            }
            .sorted { $0.run.totalSeconds < $1.run.totalSeconds }
    }

    /// Daily Race standings for a specific day.
    static func dailyLeaderboard(profiles: [PlayerProfile], dayKey: String) -> [LeaderboardEntry] {
        profiles
            .compactMap { profile in
                profile.runs
                    .filter { $0.mode == .dailyRace && $0.dayKey == dayKey }
                    .min { $0.totalSeconds < $1.totalSeconds }
                    .map { LeaderboardEntry(profile: profile, run: $0) }
            }
            .sorted { $0.run.totalSeconds < $1.run.totalSeconds }
    }

    // MARK: - Parent Corner

    static func masteryPercent(table: Int, stats: [Fact: FactStats]) -> Double {
        Double(MasteryCalculator.masteredCount(table: table, stats: stats)) / 12.0
    }

    static func masteredFactCount(stats: [Fact: FactStats]) -> Int {
        stats.values.filter(\.mastered).count
    }

    struct WeekSummary {
        let runCount: Int
        let daysPlayed: Int
        let averageAccuracy: Double
        let totalPracticeSeconds: TimeInterval
        let personalBests: Int
    }

    static func lastSevenDays(for profile: PlayerProfile, now: Date = .now) -> WeekSummary {
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: now) ?? now
        let recent = profile.runs.filter { $0.date >= cutoff }
        let days = Set(recent.map { DayKey.from($0.date) })
        let accuracy = recent.isEmpty
            ? 0
            : recent.map(\.accuracy).reduce(0, +) / Double(recent.count)
        return WeekSummary(
            runCount: recent.count,
            daysPlayed: days.count,
            averageAccuracy: accuracy,
            totalPracticeSeconds: recent.map(\.totalSeconds).reduce(0, +),
            personalBests: recent.filter(\.wasPersonalBest).count
        )
    }
}

extension TimeInterval {
    /// "1:23.4" — the standard race-clock formatting used across the app.
    var raceClock: String {
        let totalTenths = Int((self * 10).rounded())
        let minutes = totalTenths / 600
        let seconds = (totalTenths % 600) / 10
        let tenths = totalTenths % 10
        return String(format: "%d:%02d.%d", minutes, seconds, tenths)
    }
}
