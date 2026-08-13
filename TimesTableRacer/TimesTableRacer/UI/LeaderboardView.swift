//
//  LeaderboardView.swift
//  TimesTableRacer
//
//  The Family Race board — entirely on-device, per mode plus today's
//  Daily Race. Built for siblings (and parents brave enough to compete).
//

import SwiftData
import SwiftUI

struct LeaderboardView: View {
    let currentProfile: PlayerProfile

    @Query(sort: \PlayerProfile.createdAt) private var profiles: [PlayerProfile]
    @State private var selection = "daily"

    /// Every mode key any family member has raced.
    private var raceableKeys: [(key: String, name: String)] {
        var seen = Set<String>()
        var out: [(String, String)] = []
        for profile in profiles {
            for run in profile.runs.sorted(by: { $0.date > $1.date }) where run.mode != .dailyRace {
                if seen.insert(run.modeKey).inserted {
                    out.append((run.modeKey, run.displayName))
                }
            }
        }
        return out
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                picker
                if selection == "daily" {
                    dailyBoard
                } else {
                    modeBoard(modeKey: selection)
                }
            }
            .padding(18)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(SunnyBackground())
        .navigationTitle("Family Race")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var picker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("📅 Today's Race", key: "daily")
                ForEach(raceableKeys, id: \.key) { entry in
                    chip(entry.name, key: entry.key)
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private func chip(_ label: String, key: String) -> some View {
        Button {
            selection = key
            Haptics.tap()
        } label: {
            Text(label)
                .font(AppFont.fredoka(14, weight: 600))
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(selection == key ? Palette.sun : .white)
                        .overlay(Capsule().strokeBorder(Palette.ink, lineWidth: 2))
                )
        }
    }

    // MARK: - Boards

    private var dailyBoard: some View {
        let dayKey = DayKey.from()
        let entries = StatsQueries.dailyLeaderboard(profiles: profiles, dayKey: dayKey)
        return VStack(spacing: 12) {
            Text("Everyone races the SAME grid today.\nOne shuffle, whole family — who's fastest?")
                .font(AppFont.nunito(13.5, weight: 800))
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)
            board(entries: entries, emptyText: "No Daily Races yet today.\nBe the first on the board!")
        }
    }

    private func modeBoard(modeKey: String) -> some View {
        board(
            entries: StatsQueries.leaderboard(profiles: profiles, modeKey: modeKey),
            emptyText: "Nobody has raced this yet.\nClaim the top spot!"
        )
    }

    private func board(entries: [LeaderboardEntry], emptyText: String) -> some View {
        VStack(spacing: 10) {
            if entries.isEmpty {
                VStack(spacing: 10) {
                    Text("🏆").font(.system(size: 52))
                    Text(emptyText)
                        .font(AppFont.fredoka(16, weight: 600))
                        .foregroundStyle(Palette.inkSoft)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, 40)
            } else {
                ForEach(Array(entries.enumerated()), id: \.element.id) { rank, entry in
                    row(rank: rank, entry: entry)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .inkCard()
    }

    private func row(rank: Int, entry: LeaderboardEntry) -> some View {
        let medals = ["🥇", "🥈", "🥉"]
        let isMe = entry.profile.id == currentProfile.id
        return HStack(spacing: 12) {
            Text(rank < medals.count ? medals[rank] : "  \(rank + 1).")
                .font(AppFont.fredoka(20, weight: 700))
                .frame(width: 40, alignment: .leading)
            Text(entry.profile.avatar).font(.system(size: 28))
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.profile.name + (isMe ? " (you!)" : ""))
                    .font(AppFont.fredoka(16, weight: 600))
                    .foregroundStyle(Palette.ink)
                Text("\(Int((entry.run.accuracy * 100).rounded()))% accuracy")
                    .font(AppFont.nunito(11.5, weight: 700))
                    .foregroundStyle(Palette.inkSoft)
            }
            Spacer()
            Text(entry.run.totalSeconds.raceClock)
                .font(AppFont.fredoka(19, weight: 700))
                .foregroundStyle(Palette.ink)
                .monospacedDigit()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isMe ? Palette.sun.opacity(0.35) : Color(hex: 0xFBF7FF))
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rank \(rank + 1): \(entry.profile.name), \(entry.run.totalSeconds.raceClock)")
    }
}
