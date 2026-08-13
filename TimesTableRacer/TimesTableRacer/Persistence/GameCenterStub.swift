//
//  GameCenterStub.swift
//  TimesTableRacer
//
//  v1 ships with strictly on-device family leaderboards (Kids category:
//  zero data collection, fully offline). This seam is where online Game
//  Center leaderboards would plug in later, behind the parental gate.
//
//  Future integration sketch:
//    1. Add a `GameKitLeaderboardService` conforming to `LeaderboardService`
//       that authenticates GKLocalPlayer and submits `GKLeaderboard` scores
//       using `scoreID(for:)` as the leaderboard identifier.
//    2. Gate enabling it behind `ParentalGateView` (Parent Corner toggle) —
//       Kids-category apps may only expose Game Center after a gate, and
//       the privacy label must be updated accordingly.
//    3. Swap `LeaderboardServiceHolder.shared.service` at launch based on
//       the parent's stored consent.
//

import Foundation

protocol LeaderboardService {
    /// Human-readable name shown in Parent Corner ("This device only", …).
    var scopeDescription: String { get }
    /// Submit a finished run. On-device implementation is a no-op because
    /// SwiftData already holds the family leaderboard's source of truth.
    func submit(totalSeconds: TimeInterval, modeKey: String, profileName: String)
}

/// The only implementation shipped in v1.
struct LocalOnlyLeaderboardService: LeaderboardService {
    var scopeDescription: String { "This device only — nothing leaves the iPad/iPhone." }
    func submit(totalSeconds: TimeInterval, modeKey: String, profileName: String) {
        // Intentionally empty: family leaderboards are computed straight
        // from SwiftData (see StatsQueries.leaderboard).
    }

    /// Stable identifiers reserved for future Game Center leaderboards so
    /// historical mode keys map cleanly, e.g. "ttr.gridSprint-12".
    static func scoreID(for modeKey: String) -> String { "ttr.\(modeKey)" }
}

enum LeaderboardServiceHolder {
    static let service: LeaderboardService = LocalOnlyLeaderboardService()
}
