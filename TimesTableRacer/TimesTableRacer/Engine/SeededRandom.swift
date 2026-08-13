//
//  SeededRandom.swift
//  TimesTableRacer
//
//  Deterministic random number generation. The Daily Race depends on every
//  device producing the identical shuffle for the same calendar day, so the
//  generator and the seed derivation are fixed and must never change.
//

import Foundation

/// SplitMix64 — tiny, fast, and stable across platforms.
struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed
    }

    /// Seeds from an arbitrary string (e.g. a "2026-08-13" day key) using FNV-1a.
    init(seedString: String) {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in seedString.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        self.init(seed: hash)
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

enum DayKey {
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()

    /// Local-calendar day key, e.g. "2026-08-13". Used for streaks and the Daily Race seed.
    static func from(_ date: Date = .now) -> String {
        formatter.string(from: date)
    }

    static func date(from key: String) -> Date? {
        formatter.date(from: key)
    }
}
