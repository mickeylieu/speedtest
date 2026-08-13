//
//  ExportService.swift
//  TimesTableRacer
//
//  Parent Corner data export: the complete local history as pretty-printed
//  JSON, handed to the iOS share sheet. This is the backup / device-move
//  path — the app itself never sends data anywhere.
//

import Foundation

struct ExportFile: Codable {
    struct ProfileDTO: Codable {
        var name: String
        var avatar: String
        var createdAt: Date
        var tokens: Int
        var lifetimeTokens: Int
        var ownedAvatars: [String]
        var ownedThemeIDs: [String]
        var ownedConfettiIDs: [String]
        var collectedJokeIDs: [Int]
        var earnedBadgeIDs: [String]
        var playedDayKeys: [String]
        var runs: [RunDTO]
        var attempts: [AttemptDTO]
    }

    struct RunDTO: Codable {
        var date: Date
        var mode: String
        var modeKey: String
        var gridSize: Int
        var table: Int
        var dayKey: String?
        var totalSeconds: TimeInterval
        var penaltySeconds: TimeInterval
        var firstTryCount: Int
        var totalCount: Int
        var bestStreak: Int
        var tokensEarned: Int
        var wasPersonalBest: Bool
    }

    struct AttemptDTO: Codable {
        var fact: String
        var date: Date
        var seconds: TimeInterval
        var firstTry: Bool
        var revealed: Bool
        var mode: String
    }

    var app = "Times Table Racer"
    var formatVersion = 1
    var exportedAt: Date
    var profiles: [ProfileDTO]
}

enum ExportService {

    static func makeExport(profiles: [PlayerProfile]) -> ExportFile {
        ExportFile(
            exportedAt: .now,
            profiles: profiles.map { profile in
                ExportFile.ProfileDTO(
                    name: profile.name,
                    avatar: profile.avatar,
                    createdAt: profile.createdAt,
                    tokens: profile.tokens,
                    lifetimeTokens: profile.lifetimeTokens,
                    ownedAvatars: profile.ownedAvatars,
                    ownedThemeIDs: profile.ownedThemeIDs,
                    ownedConfettiIDs: profile.ownedConfettiIDs,
                    collectedJokeIDs: profile.collectedJokeIDs,
                    earnedBadgeIDs: profile.earnedBadgeIDs,
                    playedDayKeys: profile.playedDayKeys,
                    runs: profile.runs
                        .sorted { $0.date < $1.date }
                        .map { run in
                            ExportFile.RunDTO(
                                date: run.date, mode: run.modeRaw, modeKey: run.modeKey,
                                gridSize: run.gridSize, table: run.table, dayKey: run.dayKey,
                                totalSeconds: run.totalSeconds, penaltySeconds: run.penaltySeconds,
                                firstTryCount: run.firstTryCount, totalCount: run.totalCount,
                                bestStreak: run.bestStreak, tokensEarned: run.tokensEarned,
                                wasPersonalBest: run.wasPersonalBest
                            )
                        },
                    attempts: profile.attempts
                        .sorted { $0.date < $1.date }
                        .map { attempt in
                            ExportFile.AttemptDTO(
                                fact: attempt.fact.key, date: attempt.date,
                                seconds: attempt.seconds, firstTry: attempt.firstTry,
                                revealed: attempt.revealed, mode: attempt.modeRaw
                            )
                        }
                )
            }
        )
    }

    /// Writes the export to a temp file and returns its URL for ShareLink.
    static func exportURL(profiles: [PlayerProfile]) throws -> URL {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(makeExport(profiles: profiles))
        let stamp = DayKey.from()
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("TimesTableRacer-\(stamp).json")
        try data.write(to: url, options: .atomic)
        return url
    }
}
