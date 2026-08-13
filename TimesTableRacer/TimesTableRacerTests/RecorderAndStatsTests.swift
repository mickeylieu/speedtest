//
//  RecorderAndStatsTests.swift
//  TimesTableRacerTests
//
//  End-of-run bookkeeping against an in-memory SwiftData store: personal
//  bests + bonus tokens + joke reveal (acceptance test 3), the family
//  leaderboard (acceptance test 1), and the weekly trend data that feeds
//  the progress chart (acceptance test 2).
//

import SwiftData
import XCTest
@testable import TimesTableRacer

@MainActor
final class RecorderAndStatsTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUp() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(
            for: PlayerProfile.self, RunRecord.self, FactAttempt.self,
            configurations: config
        )
        context = ModelContext(container)
    }

    private func makeResult(config: GameConfig = .gridSprint(size: 6),
                            date: Date = .now,
                            totalSeconds: TimeInterval,
                            perfect: Bool = true,
                            revealedFact: Fact? = nil) -> RunResult {
        var outcomes: [FactOutcome] = []
        for a in 1...6 {
            for b in 1...6 {
                let fact = Fact(a: a, b: b)
                if fact == revealedFact {
                    outcomes.append(FactOutcome(fact: fact, seconds: 9, firstTry: false, revealed: true))
                } else {
                    outcomes.append(FactOutcome(fact: fact, seconds: 2,
                                                firstTry: perfect || a != 1 || b != 1,
                                                revealed: false))
                }
            }
        }
        return RunResult(config: config, date: date, totalSeconds: totalSeconds,
                         penaltySeconds: revealedFact == nil ? 0 : 4,
                         outcomes: outcomes, answerTokens: 36, bestStreak: 6)
    }

    // MARK: - Acceptance 3: PB → celebration, bonus tokens, joke card

    func testFirstRunSetsBaselineAndBeatingItPaysThePBBonus() throws {
        let profile = PlayerProfile(name: "Milo", avatar: "🦊")
        context.insert(profile)

        let first = GameResultRecorder.record(
            makeResult(totalSeconds: 120), for: profile, in: context)
        XCTAssertTrue(first.isPersonalBest)
        XCTAssertNil(first.previousBest)
        XCTAssertEqual(first.tokens.personalBest, RewardRules.newPersonalBestBonus)
        XCTAssertEqual(first.tokens.perfect, RewardRules.perfectAccuracyBonus)
        XCTAssertEqual(first.tokens.dailyStreak, RewardRules.dailyStreakBonus)
        XCTAssertNotNil(first.revealedJoke, "every completed run reveals a joke card")
        XCTAssertEqual(profile.collectedJokeIDs.count, 1)
        XCTAssertEqual(profile.tokens, first.tokens.total)

        // Slower second run: no PB bonus, no second daily bonus.
        let slower = GameResultRecorder.record(
            makeResult(totalSeconds: 150), for: profile, in: context)
        XCTAssertFalse(slower.isPersonalBest)
        XCTAssertEqual(slower.previousBest, 120)
        XCTAssertEqual(slower.tokens.personalBest, 0)
        XCTAssertEqual(slower.tokens.dailyStreak, 0)

        // Faster third run: PB again, and a fresh joke.
        let faster = GameResultRecorder.record(
            makeResult(totalSeconds: 100), for: profile, in: context)
        XCTAssertTrue(faster.isPersonalBest)
        XCTAssertEqual(faster.previousBest, 120)
        XCTAssertEqual(profile.collectedJokeIDs.count, 3)
        XCTAssertEqual(Set(profile.collectedJokeIDs).count, 3, "no duplicate joke cards")
        XCTAssertEqual(profile.runs.count, 3)
    }

    func testPersonalBestsAreTrackedPerModeKey() throws {
        let profile = PlayerProfile(name: "Zia", avatar: "🚀")
        context.insert(profile)

        _ = GameResultRecorder.record(makeResult(totalSeconds: 120), for: profile, in: context)
        // A different grid size is a different race — always a fresh PB.
        let other = GameResultRecorder.record(
            makeResult(config: .gridSprint(size: 12), totalSeconds: 500),
            for: profile, in: context)
        XCTAssertTrue(other.isPersonalBest)
    }

    // MARK: - Acceptance 4: revealed fact lands in the next Tricky Twelve

    func testRevealedFactFlowsIntoTrickyTwelve() throws {
        let profile = PlayerProfile(name: "Ada", avatar: "🐢")
        context.insert(profile)
        let hard = Fact(a: 6, b: 6)

        _ = GameResultRecorder.record(
            makeResult(totalSeconds: 200, revealedFact: hard), for: profile, in: context)

        let attempts = StatsQueries.samples(for: profile)
        XCTAssertEqual(attempts.count, 36, "a response time is recorded for every fact")
        let picks = MasteryCalculator.trickyTwelve(attempts: attempts)
        XCTAssertEqual(picks.first, hard,
                       "the revealed fact must appear in the next Tricky Twelve")
    }

    // MARK: - Acceptance 1: family leaderboard

    func testFamilyLeaderboardRanksProfilesByBestTime() throws {
        let kid = PlayerProfile(name: "Milo", avatar: "🦊")
        let parent = PlayerProfile(name: "Sam", avatar: "🤖")
        context.insert(kid)
        context.insert(parent)
        let config = GameConfig.gridSprint(size: 12)

        _ = GameResultRecorder.record(makeResult(config: config, totalSeconds: 300), for: kid, in: context)
        _ = GameResultRecorder.record(makeResult(config: config, totalSeconds: 250), for: parent, in: context)
        _ = GameResultRecorder.record(makeResult(config: config, totalSeconds: 240), for: kid, in: context)

        let board = StatsQueries.leaderboard(profiles: [kid, parent], modeKey: config.modeKey)
        XCTAssertEqual(board.map(\.profile.name), ["Milo", "Sam"])
        XCTAssertEqual(board[0].run.totalSeconds, 240, "each racer's best run counts")

        // Daily Race board only counts today's day key.
        let daily = GameConfig.dailyRace()
        _ = GameResultRecorder.record(makeResult(config: daily, totalSeconds: 111), for: parent, in: context)
        let dailyBoard = StatsQueries.dailyLeaderboard(profiles: [kid, parent], dayKey: DayKey.from())
        XCTAssertEqual(dailyBoard.map(\.profile.name), ["Sam"])
    }

    // MARK: - Acceptance 2: multi-day history feeds the trend chart

    func testRunsAcrossThreeDaysProduceTrendAndHeatmapData() throws {
        let profile = PlayerProfile(name: "Nia", avatar: "🌈")
        context.insert(profile)
        let calendar = Calendar.current
        // Three separate (simulated) days, two weeks apart, getting faster.
        let dates = [-15, -8, 0].map { calendar.date(byAdding: .day, value: $0, to: .now)! }
        for (i, date) in dates.enumerated() {
            _ = GameResultRecorder.record(
                makeResult(date: date, totalSeconds: 300 - TimeInterval(i * 60)),
                for: profile, in: context)
        }

        let weekly = StatsQueries.weeklyBests(for: profile, modeKey: "gridSprint-6")
        XCTAssertGreaterThanOrEqual(weekly.count, 2, "chart needs a visible trend")
        XCTAssertGreaterThan(weekly.first!.bestSeconds, weekly.last!.bestSeconds,
                             "the trend shows the racer getting faster")

        let stats = StatsQueries.factStats(for: profile)
        XCTAssertEqual(stats.count, 36, "heatmap has data for every raced fact")
        XCTAssertNotNil(stats[Fact(a: 6, b: 6)]?.medianSeconds)
        XCTAssertEqual(profile.playedDayKeys.count, 3, "streak calendar marks all three days")
    }

    // MARK: - Export

    func testExportContainsFullHistory() throws {
        let profile = PlayerProfile(name: "Ivy", avatar: "🍓")
        context.insert(profile)
        _ = GameResultRecorder.record(makeResult(totalSeconds: 90), for: profile, in: context)

        let export = ExportService.makeExport(profiles: [profile])
        XCTAssertEqual(export.profiles.count, 1)
        XCTAssertEqual(export.profiles[0].runs.count, 1)
        XCTAssertEqual(export.profiles[0].attempts.count, 36)

        let url = try ExportService.exportURL(profiles: [profile])
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(ExportFile.self, from: data)
        XCTAssertEqual(decoded.profiles.first?.name, "Ivy")
    }
}
