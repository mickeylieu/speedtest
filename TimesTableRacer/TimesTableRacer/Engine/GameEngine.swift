//
//  GameEngine.swift
//  TimesTableRacer
//
//  The pure game-session state machine: cell sequence, count-up clock with
//  penalties, auto-submit input, streaks and live token earning. It knows
//  nothing about SwiftUI, SwiftData, sound or haptics — the UI observes it
//  and reacts to `onEvent` callbacks, which keeps the engine portable.
//

import Foundation
import Observation

enum GameEvent {
    case correct(fast: Bool, onFire: Bool)
    case wrong
    case reveal(answer: Int)
    case fireStarted
    case finished
}

/// What happened to one cell, kept for stats once the run ends.
struct FactOutcome {
    let fact: Fact
    /// Thinking time until the cell resolved (correct or revealed), in seconds.
    let seconds: TimeInterval
    /// Correct on the first try, with no misses.
    let firstTry: Bool
    /// The answer had to be revealed after two misses — marked for review.
    let revealed: Bool
}

struct RunResult {
    let config: GameConfig
    let date: Date
    /// Final clock: wall time plus all penalties.
    let totalSeconds: TimeInterval
    let penaltySeconds: TimeInterval
    let outcomes: [FactOutcome]
    /// Tokens earned from correct answers during the run (before bonuses).
    let answerTokens: Int
    let bestStreak: Int

    var totalCount: Int { outcomes.count }
    var firstTryCount: Int { outcomes.filter(\.firstTry).count }
    var revealedCount: Int { outcomes.filter(\.revealed).count }
    var accuracy: Double {
        totalCount == 0 ? 0 : Double(firstTryCount) / Double(totalCount)
    }
    var isPerfect: Bool { firstTryCount == totalCount && totalCount > 0 }
}

@MainActor
@Observable
final class GameEngine {
    enum Phase: Equatable {
        case ready
        case running
        /// Two misses: the answer is being shown before auto-advancing.
        case revealing
        case finished
    }

    struct Cell: Identifiable {
        enum Fill: Equatable {
            case pending
            case correct
            case revealed
        }

        let id: Int
        let fact: Fact
        var fill: Fill = .pending
        var misses = 0
        var seconds: TimeInterval?
    }

    let config: GameConfig
    let plan: GridPlan

    private(set) var cells: [Cell]
    private(set) var activeIndex = 0
    private(set) var typed = ""
    private(set) var penalty: TimeInterval = 0
    private(set) var phase: Phase = .ready
    private(set) var streak = 0
    private(set) var bestStreak = 0
    private(set) var answerTokens = 0
    /// Increments on every wrong answer so the UI can re-trigger the wobble.
    private(set) var wobbleCount = 0

    var onEvent: (@MainActor (GameEvent) -> Void)?

    private var startDate: Date?
    private var cellStartDate: Date?
    private var frozenTotal: TimeInterval?
    private var revealTask: Task<Void, Never>?

    init(config: GameConfig, trickyFacts: [Fact] = []) {
        self.config = config
        let plan = GridPlan.make(for: config, trickyFacts: trickyFacts)
        self.plan = plan
        self.cells = plan.facts.enumerated().map { Cell(id: $0.offset, fact: $0.element) }
    }

    var activeCell: Cell? {
        cells.indices.contains(activeIndex) ? cells[activeIndex] : nil
    }

    var onFire: Bool { streak >= RewardRules.fireStreak }

    var solvedCount: Int { cells.filter { $0.fill != .pending }.count }

    var progress: Double {
        cells.isEmpty ? 0 : Double(solvedCount) / Double(cells.count)
    }

    /// The count-up clock the player sees: elapsed wall time + penalties.
    func elapsed(at date: Date = .now) -> TimeInterval {
        if let frozenTotal { return frozenTotal }
        guard let startDate else { return 0 }
        return max(0, date.timeIntervalSince(startDate)) + penalty
    }

    // MARK: - Input

    func start(at date: Date = .now) {
        guard phase == .ready else { return }
        phase = .running
        startDate = date
        cellStartDate = date
    }

    func tap(digit: Int, at date: Date = .now) {
        guard phase == .running, (0...9).contains(digit) else { return }
        guard typed.count < 3 else { return }
        typed.append(String(digit))
        evaluateIfComplete(at: date)
    }

    func backspace() {
        guard phase == .running, !typed.isEmpty else { return }
        typed.removeLast()
    }

    func cancel() {
        revealTask?.cancel()
        phase = .finished
    }

    // MARK: - Core loop

    private func evaluateIfComplete(at date: Date) {
        guard let cell = activeCell else { return }
        let expected = String(cell.fact.answer)
        // Auto-submit the moment the typed digits reach the answer's length.
        guard typed.count >= expected.count else { return }
        if typed == expected {
            handleCorrect(at: date)
        } else {
            handleWrong(at: date)
        }
    }

    private func handleCorrect(at date: Date) {
        let thinkTime = date.timeIntervalSince(cellStartDate ?? date)
        let firstTry = cells[activeIndex].misses == 0
        cells[activeIndex].fill = .correct
        cells[activeIndex].seconds = thinkTime

        let fast = firstTry && thinkTime <= RewardRules.fastAnswerSeconds
        streak = fast ? streak + 1 : 0
        bestStreak = max(bestStreak, streak)
        if streak == RewardRules.fireStreak {
            onEvent?(.fireStarted)
        }
        answerTokens += onFire ? RewardRules.tokensPerCorrectOnFire : RewardRules.tokensPerCorrect
        onEvent?(.correct(fast: fast, onFire: onFire))
        advance(at: date)
    }

    private func handleWrong(at date: Date) {
        penalty += RewardRules.wrongPenaltySeconds
        streak = 0
        typed = ""
        cells[activeIndex].misses += 1
        wobbleCount += 1
        if cells[activeIndex].misses >= RewardRules.missesBeforeReveal {
            reveal(at: date)
        } else {
            onEvent?(.wrong)
        }
    }

    private func reveal(at date: Date) {
        guard let cell = activeCell else { return }
        phase = .revealing
        cells[activeIndex].fill = .revealed
        cells[activeIndex].seconds = date.timeIntervalSince(cellStartDate ?? date)
        typed = String(cell.fact.answer)
        onEvent?(.reveal(answer: cell.fact.answer))
        revealTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard let self, !Task.isCancelled, self.phase == .revealing else { return }
            self.phase = .running
            self.advance(at: .now)
        }
    }

    private func advance(at date: Date) {
        typed = ""
        if activeIndex >= cells.count - 1 {
            finish(at: date)
        } else {
            activeIndex += 1
            cellStartDate = date
        }
    }

    private func finish(at date: Date) {
        frozenTotal = elapsed(at: date)
        phase = .finished
        onEvent?(.finished)
    }

    // MARK: - Results

    /// Only valid once `phase == .finished` via natural completion.
    func result(at date: Date = .now) -> RunResult {
        RunResult(
            config: config,
            date: date,
            totalSeconds: frozenTotal ?? elapsed(at: date),
            penaltySeconds: penalty,
            outcomes: cells.map { cell in
                FactOutcome(
                    fact: cell.fact,
                    seconds: cell.seconds ?? 0,
                    firstTry: cell.fill == .correct && cell.misses == 0,
                    revealed: cell.fill == .revealed
                )
            },
            answerTokens: answerTokens,
            bestStreak: bestStreak
        )
    }
}
