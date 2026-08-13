//
//  GridPlan.swift
//  TimesTableRacer
//
//  Builds the shuffled fact sequence for a run. Rows AND columns are
//  shuffled (same trick as the worksheet app) so kids must recall facts
//  rather than count along a pattern.
//

import Foundation

struct GridPlan {
    enum Layout {
        /// Classic worksheet grid: header row of column factors, header
        /// column of row factors, facts filled row-major.
        case matrix(rows: [Int], cols: [Int])
        /// A simple sequence of facts (Tricky Twelve).
        case strip
    }

    let layout: Layout
    let facts: [Fact]

    var count: Int { facts.count }

    /// For matrix layouts: the (rowIndex, colIndex) of the fact at `index`.
    func position(of index: Int) -> (row: Int, col: Int)? {
        guard case .matrix(_, let cols) = layout, !cols.isEmpty else { return nil }
        return (index / cols.count, index % cols.count)
    }

    // MARK: - Builders

    static func make(for config: GameConfig, trickyFacts: [Fact] = []) -> GridPlan {
        switch config.mode {
        case .gridSprint:
            var rng = SystemRandomNumberGenerator()
            return matrixPlan(size: config.gridSize, using: &rng)
        case .dailyRace:
            // One shared seed per day: every family member gets the identical grid.
            var rng = SeededRandom(seedString: "ttr-daily-\(config.dayKey ?? DayKey.from())")
            return matrixPlan(size: config.gridSize, using: &rng)
        case .singleTable:
            var rng = SystemRandomNumberGenerator()
            let cols = Array(1...12).shuffled(using: &rng)
            return GridPlan(
                layout: .matrix(rows: [config.table], cols: cols),
                facts: cols.map { Fact(a: config.table, b: $0) }
            )
        case .trickyTwelve:
            var rng = SystemRandomNumberGenerator()
            let facts = trickyFacts.shuffled(using: &rng)
            return GridPlan(layout: .strip, facts: facts)
        }
    }

    private static func matrixPlan<R: RandomNumberGenerator>(size: Int, using rng: inout R) -> GridPlan {
        let rows = Array(1...size).shuffled(using: &rng)
        let cols = Array(1...size).shuffled(using: &rng)
        var facts: [Fact] = []
        facts.reserveCapacity(size * size)
        for r in rows {
            for c in cols {
                facts.append(Fact(a: r, b: c))
            }
        }
        return GridPlan(layout: .matrix(rows: rows, cols: cols), facts: facts)
    }

    /// Sensible fillers when a player hasn't attempted 12 distinct facts yet:
    /// the classically tricky zone of the times table.
    static let classicTrickyFacts: [Fact] = [
        Fact(a: 7, b: 8), Fact(a: 6, b: 9), Fact(a: 8, b: 6), Fact(a: 7, b: 6),
        Fact(a: 9, b: 7), Fact(a: 12, b: 8), Fact(a: 11, b: 12), Fact(a: 9, b: 8),
        Fact(a: 6, b: 6), Fact(a: 12, b: 7), Fact(a: 8, b: 8), Fact(a: 9, b: 12),
    ]
}
