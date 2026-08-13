//
//  MasteryAndPlanTests.swift
//  TimesTableRacerTests
//
//  Grid generation (shuffled rows AND columns, deterministic Daily Race
//  seed) and the mastery / Tricky Twelve maths.
//

import XCTest
@testable import TimesTableRacer

@MainActor
final class MasteryAndPlanTests: XCTestCase {

    // MARK: - Grid plans

    func testGridSprintShufflesRowsAndColumnsAsPermutations() {
        let plan = GridPlan.make(for: .gridSprint(size: 12))
        guard case .matrix(let rows, let cols) = plan.layout else {
            return XCTFail("expected matrix layout")
        }
        XCTAssertEqual(rows.sorted(), Array(1...12))
        XCTAssertEqual(cols.sorted(), Array(1...12))
        XCTAssertEqual(plan.facts.count, 144)
        // Row-major fill matches the headers.
        XCTAssertEqual(plan.facts[0], Fact(a: rows[0], b: cols[0]))
        XCTAssertEqual(plan.facts[13], Fact(a: rows[1], b: cols[1]))
    }

    func testDailyRaceIsIdenticalForSameDayAndDifferentAcrossDays() {
        let dayA1 = GridPlan.make(for: .dailyRace(dayKey: "2026-08-13"))
        let dayA2 = GridPlan.make(for: .dailyRace(dayKey: "2026-08-13"))
        let dayB = GridPlan.make(for: .dailyRace(dayKey: "2026-08-14"))

        XCTAssertEqual(dayA1.facts, dayA2.facts,
                       "everyone in the family must race the identical grid")
        XCTAssertNotEqual(dayA1.facts, dayB.facts,
                          "a new day should deal a new grid")
        XCTAssertEqual(dayA1.facts.count,
                       GameConfig.dailyRaceSize * GameConfig.dailyRaceSize)
    }

    func testSingleTablePlanCoversTheWholeTableOnce() {
        let plan = GridPlan.make(for: .singleTable(7))
        XCTAssertEqual(plan.facts.count, 12)
        XCTAssertEqual(Set(plan.facts.map(\.a)), [7])
        XCTAssertEqual(plan.facts.map(\.b).sorted(), Array(1...12))
    }

    // MARK: - Mastery

    private func sample(_ fact: Fact, secondsAgo: TimeInterval, seconds: TimeInterval,
                        firstTry: Bool = true, revealed: Bool = false) -> AttemptSample {
        AttemptSample(fact: fact, date: Date(timeIntervalSinceNow: -secondsAgo),
                      seconds: seconds, firstTry: firstTry, revealed: revealed)
    }

    func testMedian() {
        XCTAssertNil(MasteryCalculator.median([]))
        XCTAssertEqual(MasteryCalculator.median([3]), 3)
        XCTAssertEqual(MasteryCalculator.median([1, 9, 3]), 3)
        XCTAssertEqual(MasteryCalculator.median([1, 2, 3, 10]), 2.5)
    }

    func testFactBecomesMasteredWhenFastAndAccurate() {
        let fact = Fact(a: 7, b: 8)
        let attempts = (0..<10).map { i in
            sample(fact, secondsAgo: TimeInterval(100 - i), seconds: 2.0)
        }
        let stats = MasteryCalculator.stats(for: fact, attempts: attempts)
        XCTAssertTrue(stats.mastered)
        XCTAssertEqual(stats.medianSeconds!, 2.0, accuracy: 0.001)
    }

    func testSlowFactIsNotMastered() {
        let fact = Fact(a: 7, b: 8)
        let attempts = (0..<10).map { i in
            sample(fact, secondsAgo: TimeInterval(100 - i), seconds: 5.0)
        }
        XCTAssertFalse(MasteryCalculator.stats(for: fact, attempts: attempts).mastered)
    }

    func testInaccurateFactIsNotMasteredEvenWhenFast() {
        let fact = Fact(a: 6, b: 9)
        // 8/10 first-try = 80% accuracy, below the 90% bar.
        let attempts = (0..<10).map { i in
            sample(fact, secondsAgo: TimeInterval(100 - i), seconds: 2.0, firstTry: i >= 2)
        }
        XCTAssertFalse(MasteryCalculator.stats(for: fact, attempts: attempts).mastered)
    }

    func testMasteryUsesOnlyTheLastTenAttempts() {
        let fact = Fact(a: 3, b: 4)
        // Ancient slow history followed by ten fast recent attempts.
        let old = (0..<20).map { i in
            sample(fact, secondsAgo: TimeInterval(10_000 - i), seconds: 9.0)
        }
        let recent = (0..<10).map { i in
            sample(fact, secondsAgo: TimeInterval(100 - i), seconds: 2.0)
        }
        let stats = MasteryCalculator.stats(for: fact, attempts: old + recent)
        XCTAssertTrue(stats.mastered, "old slowness must not haunt the racer forever")
    }

    // MARK: - Tricky Twelve (acceptance test 4's second half)

    func testRevealedFactLeadsTheNextTrickyTwelve() {
        let revealedFact = Fact(a: 12, b: 9)
        var attempts: [AttemptSample] = [
            sample(revealedFact, secondsAgo: 50, seconds: 12, firstTry: false, revealed: true),
        ]
        // Plenty of other, faster facts.
        for a in 1...4 {
            for b in 1...4 {
                attempts.append(sample(Fact(a: a, b: b), secondsAgo: TimeInterval(a * b + 60), seconds: 2))
            }
        }
        let picks = MasteryCalculator.trickyTwelve(attempts: attempts)
        XCTAssertEqual(picks.count, 12)
        XCTAssertEqual(picks.first, revealedFact,
                       "a fact that needed its answer revealed is top priority")
    }

    func testTrickyTwelvePadsWithClassicFactsWhenHistoryIsThin() {
        let picks = MasteryCalculator.trickyTwelve(attempts: [])
        XCTAssertEqual(picks.count, 12)
        XCTAssertEqual(Set(picks).count, 12, "no duplicates")
    }

    // MARK: - Streaks

    func testStreakLengthCountsConsecutiveDays() {
        let calendar = Calendar.current
        let today = Date()
        let keys = [0, 1, 2, 5].map {
            DayKey.from(calendar.date(byAdding: .day, value: -$0, to: today)!)
        }
        XCTAssertEqual(GameResultRecorder.streakLength(playedDayKeys: keys, endingAt: today), 3)
        XCTAssertEqual(GameResultRecorder.streakLength(playedDayKeys: [], endingAt: today), 0)
    }
}
