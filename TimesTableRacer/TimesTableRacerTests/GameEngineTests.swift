//
//  GameEngineTests.swift
//  TimesTableRacerTests
//
//  Engine rules: auto-submit, +2s penalty per miss (+4s before reveal),
//  reveal-after-two-misses, streak/token math, and clock arithmetic.
//

import XCTest
@testable import TimesTableRacer

@MainActor
final class GameEngineTests: XCTestCase {

    private func makeEngine() -> GameEngine {
        GameEngine(config: .trickyTwelve(), trickyFacts: GridPlan.classicTrickyFacts)
    }

    /// Types the correct answer for the active cell at the given moment.
    private func answerCorrectly(_ engine: GameEngine, at date: Date) {
        guard let fact = engine.activeCell?.fact else { return XCTFail("no active cell") }
        for char in String(fact.answer) {
            engine.tap(digit: Int(String(char))!, at: date)
        }
    }

    /// Types a wrong answer with the same digit count (so it auto-submits).
    private func answerWrongly(_ engine: GameEngine, at date: Date) {
        guard let fact = engine.activeCell?.fact else { return XCTFail("no active cell") }
        // Same digit count, guaranteed wrong: +1 unless that grows the
        // number of digits (9→10, 99→100), in which case -1.
        let wrong = String(fact.answer + 1).count > String(fact.answer).count
            ? fact.answer - 1
            : fact.answer + 1
        for char in String(wrong) {
            engine.tap(digit: Int(String(char))!, at: date)
        }
    }

    func testAutoSubmitOnCorrectAnswerAdvances() {
        let engine = makeEngine()
        let t0 = Date()
        engine.start(at: t0)
        XCTAssertEqual(engine.activeIndex, 0)

        answerCorrectly(engine, at: t0.addingTimeInterval(2))

        XCTAssertEqual(engine.activeIndex, 1)
        XCTAssertEqual(engine.cells[0].fill, .correct)
        XCTAssertEqual(engine.cells[0].seconds!, 2.0, accuracy: 0.01)
        XCTAssertEqual(engine.typed, "")
        XCTAssertEqual(engine.answerTokens, 1)
    }

    func testWrongAnswerAddsTwoSecondPenaltyAndClearsTyped() {
        let engine = makeEngine()
        let t0 = Date()
        engine.start(at: t0)

        answerWrongly(engine, at: t0.addingTimeInterval(1))

        XCTAssertEqual(engine.penalty, 2)
        XCTAssertEqual(engine.typed, "")
        XCTAssertEqual(engine.activeIndex, 0, "stays on the same cell to retry")
        XCTAssertEqual(engine.cells[0].misses, 1)
        // Clock = wall time + penalty.
        XCTAssertEqual(engine.elapsed(at: t0.addingTimeInterval(10)), 12, accuracy: 0.01)
    }

    func testTwoMissesRevealsAnswerWithFourSecondTotalPenalty() async throws {
        let engine = makeEngine()
        let t0 = Date()
        engine.start(at: t0)
        var revealed: Int?
        engine.onEvent = { if case .reveal(let answer) = $0 { revealed = answer } }
        let fact = engine.activeCell!.fact

        answerWrongly(engine, at: t0.addingTimeInterval(1))
        answerWrongly(engine, at: t0.addingTimeInterval(2))

        XCTAssertEqual(engine.penalty, 4, "two misses cost +4s in total")
        XCTAssertEqual(engine.phase, .revealing)
        XCTAssertEqual(engine.cells[0].fill, .revealed)
        XCTAssertEqual(revealed, fact.answer)
        XCTAssertEqual(engine.typed, String(fact.answer), "the answer is shown")

        // After the reveal pause the engine moves on automatically.
        try await Task.sleep(nanoseconds: 1_900_000_000)
        XCTAssertEqual(engine.phase, .running)
        XCTAssertEqual(engine.activeIndex, 1)
        let outcome = engine.result().outcomes[0]
        XCTAssertTrue(outcome.revealed)
        XCTAssertFalse(outcome.firstTry)
    }

    func testHotStreakDoublesTokens() {
        let engine = makeEngine()
        let t0 = Date()
        engine.start(at: t0)
        var fired = false
        engine.onEvent = { if case .fireStarted = $0 { fired = true } }

        // 5 fast correct answers → on fire; answers 6 and 7 pay double.
        var now = t0
        for i in 0..<7 {
            now = now.addingTimeInterval(1)   // 1s per answer = "fast"
            answerCorrectly(engine, at: now)
            if i == 4 {
                XCTAssertTrue(engine.onFire)
                XCTAssertTrue(fired)
            }
        }
        // Answers 1–4 pay single; answers 5–7 (streak ≥ 5) pay double.
        XCTAssertEqual(engine.answerTokens, 4 + 3 * 2)
        XCTAssertEqual(engine.bestStreak, 7)
    }

    func testSlowCorrectAnswerBreaksStreakButStillPays() {
        let engine = makeEngine()
        let t0 = Date()
        engine.start(at: t0)

        var now = t0
        for _ in 0..<5 {
            now = now.addingTimeInterval(1)
            answerCorrectly(engine, at: now)
        }
        XCTAssertTrue(engine.onFire)

        now = now.addingTimeInterval(10)   // slower than the 4s "fast" bar
        answerCorrectly(engine, at: now)
        XCTAssertFalse(engine.onFire)
        XCTAssertEqual(engine.streak, 0)
        // 4 singles + 1 double (the 5th, on-fire answer) + 1 single (slow).
        XCTAssertEqual(engine.answerTokens, 4 + 2 + 1)
    }

    func testFullRunFinishesWithFrozenClock() {
        let engine = makeEngine()
        let t0 = Date()
        engine.start(at: t0)
        var finished = false
        engine.onEvent = { if case .finished = $0 { finished = true } }

        var now = t0
        while engine.phase == .running {
            now = now.addingTimeInterval(2)
            answerCorrectly(engine, at: now)
        }

        XCTAssertTrue(finished)
        XCTAssertEqual(engine.phase, .finished)
        let result = engine.result()
        XCTAssertEqual(result.totalCount, 12)
        XCTAssertEqual(result.firstTryCount, 12)
        XCTAssertTrue(result.isPerfect)
        XCTAssertEqual(result.totalSeconds, 24, accuracy: 0.01)
        // Clock stays frozen after finishing.
        XCTAssertEqual(engine.elapsed(at: now.addingTimeInterval(999)), 24, accuracy: 0.01)
    }

    func testBackspaceRemovesDigit() {
        let engine = makeEngine()
        engine.start()
        let fact = engine.activeCell!.fact
        guard fact.answerDigits >= 2 else {
            // All classic tricky facts have 2-digit answers; guard anyway.
            return
        }
        engine.tap(digit: 1)
        XCTAssertEqual(engine.typed, "1")
        engine.backspace()
        XCTAssertEqual(engine.typed, "")
    }
}
