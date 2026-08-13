//
//  Fact.swift
//  TimesTableRacer
//

import Foundation

/// One multiplication fact, e.g. 7 × 8.
struct Fact: Hashable, Codable, Identifiable {
    let a: Int
    let b: Int

    var answer: Int { a * b }

    /// Stable key like "7x8" used for per-fact stat tracking.
    var key: String { "\(a)x\(b)" }
    var id: String { key }

    var display: String { "\(a) × \(b)" }

    /// Number of digits in the answer — drives the number pad's auto-submit.
    var answerDigits: Int { String(answer).count }

    init(a: Int, b: Int) {
        self.a = a
        self.b = b
    }

    init?(key: String) {
        let parts = key.split(separator: "x")
        guard parts.count == 2, let a = Int(parts[0]), let b = Int(parts[1]) else { return nil }
        self.init(a: a, b: b)
    }
}
