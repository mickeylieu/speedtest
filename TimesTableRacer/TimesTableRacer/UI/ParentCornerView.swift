//
//  ParentCornerView.swift
//  TimesTableRacer
//
//  Grown-ups only, behind a standard parental gate (solve a written
//  multiplication). Deeper stats, per-table mastery, weekly summary,
//  profile management, and full JSON export via the share sheet.
//

import SwiftData
import SwiftUI

struct ParentCornerView: View {
    let currentProfile: PlayerProfile

    @State private var unlocked = false

    var body: some View {
        Group {
            if unlocked {
                ParentDashboardView(initialProfile: currentProfile)
            } else {
                ParentalGateView { unlocked = true }
            }
        }
        .background(SunnyBackground())
        .navigationTitle("Parent Corner")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Parental gate

/// Kids-category standard gate: type the answer to a written (word-form)
/// multiplication an early reader can't pattern-match.
struct ParentalGateView: View {
    let onUnlock: () -> Void

    @State private var a = Int.random(in: 13...19)
    @State private var b = Int.random(in: 4...9)
    @State private var typed = ""
    @State private var wrongAttempts = 0

    private static let numberWords = [
        13: "thirteen", 14: "fourteen", 15: "fifteen", 16: "sixteen",
        17: "seventeen", 18: "eighteen", 19: "nineteen",
        4: "four", 5: "five", 6: "six", 7: "seven", 8: "eight", 9: "nine",
    ]

    var body: some View {
        VStack(spacing: 20) {
            Text("🔒")
                .font(.system(size: 48))
            Text("Ask a grown-up")
                .font(AppFont.fredoka(24, weight: 700))
                .foregroundStyle(Palette.ink)
            Text("To open the Parent Corner, multiply\n**\(Self.numberWords[a] ?? "")** by **\(Self.numberWords[b] ?? "")** and type the answer.")
                .font(AppFont.nunito(15, weight: 700))
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)

            Text(typed.isEmpty ? "· · ·" : typed)
                .font(AppFont.fredoka(34, weight: 700))
                .foregroundStyle(Palette.ink)
                .frame(width: 140, height: 60)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Palette.ink, lineWidth: 2.5)
                        )
                )

            if wrongAttempts > 0 {
                Text("Not quite — try again.")
                    .font(AppFont.nunito(13, weight: 800))
                    .foregroundStyle(Palette.bubblegum)
            }

            gatePad
        }
        .padding(24)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity)
    }

    private var gatePad: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
            ForEach(1...9, id: \.self) { digit in
                gateKey("\(digit)") { append("\(digit)") }
            }
            gateKey("⌫") { if !typed.isEmpty { typed.removeLast() } }
            gateKey("0") { append("0") }
            gateKey("OK") { check() }
        }
        .frame(maxWidth: 300)
    }

    private func gateKey(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(AppFont.fredoka(20, weight: 600))
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(label == "OK" ? Palette.mint : .white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Palette.ink, lineWidth: 2)
                        )
                )
        }
        .accessibilityLabel(label == "⌫" ? "Delete" : label)
    }

    private func append(_ digit: String) {
        guard typed.count < 4 else { return }
        typed += digit
    }

    private func check() {
        if Int(typed) == a * b {
            Haptics.celebrate()
            onUnlock()
        } else {
            wrongAttempts += 1
            typed = ""
            // New question after a miss, so it can't be brute-forced by taps.
            a = Int.random(in: 13...19)
            b = Int.random(in: 4...9)
            Haptics.wobble()
        }
    }
}

// MARK: - Dashboard

private struct ParentDashboardView: View {
    let initialProfile: PlayerProfile

    @Query(sort: \PlayerProfile.createdAt) private var profiles: [PlayerProfile]
    @Environment(\.modelContext) private var context
    @AppStorage("selectedProfileID") private var selectedProfileID = ""

    @State private var selectedID: UUID?
    @State private var exportURL: URL?
    @State private var deletingProfile: PlayerProfile?

    private var profile: PlayerProfile {
        // Fall back to any surviving profile so a deletion never leaves the
        // dashboard pointing at a removed model.
        profiles.first { $0.id == selectedID } ?? profiles.first ?? initialProfile
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                profilePicker
                weekSummaryCard
                masteryCard
                historyCard
                exportCard
                aboutCard
            }
            .padding(18)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .onAppear { selectedID = initialProfile.id }
        .confirmationDialog(
            "Delete \(deletingProfile?.name ?? "")? All progress, tokens and jokes will be gone forever.",
            isPresented: Binding(get: { deletingProfile != nil }, set: { if !$0 { deletingProfile = nil } }),
            titleVisibility: .visible
        ) {
            Button("Delete profile", role: .destructive) {
                if let doomed = deletingProfile {
                    if selectedProfileID == doomed.id.uuidString { selectedProfileID = "" }
                    if selectedID == doomed.id { selectedID = nil }
                    context.delete(doomed)
                    try? context.save()
                }
                deletingProfile = nil
            }
        }
    }

    private var profilePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(profiles) { p in
                    Button {
                        selectedID = p.id
                    } label: {
                        HStack(spacing: 6) {
                            Text(p.avatar)
                            Text(p.name)
                                .font(AppFont.fredoka(14, weight: 600))
                                .foregroundStyle(Palette.ink)
                        }
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(p.id == profile.id ? Palette.sun : .white)
                                .overlay(Capsule().strokeBorder(Palette.ink, lineWidth: 2))
                        )
                    }
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private var weekSummaryCard: some View {
        let week = StatsQueries.lastSevenDays(for: profile)
        return VStack(alignment: .leading, spacing: 10) {
            Text("This week — \(profile.name)")
                .font(AppFont.fredoka(18, weight: 700))
                .foregroundStyle(Palette.ink)
            Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 6) {
                GridRow {
                    summaryStat("Runs", "\(week.runCount)")
                    summaryStat("Days played", "\(week.daysPlayed)/7")
                }
                GridRow {
                    summaryStat("Avg accuracy", "\(Int((week.averageAccuracy * 100).rounded()))%")
                    summaryStat("Practice time", practiceString(week.totalPracticeSeconds))
                }
                GridRow {
                    summaryStat("Personal bests", "\(week.personalBests)")
                    summaryStat("Lifetime tokens", "\(profile.lifetimeTokens)")
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .inkCard()
    }

    private func practiceString(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds) / 60
        return minutes < 60 ? "\(minutes) min" : String(format: "%dh %02dm", minutes / 60, minutes % 60)
    }

    private func summaryStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value)
                .font(AppFont.fredoka(18, weight: 700))
                .foregroundStyle(Palette.ink)
            Text(label)
                .font(AppFont.nunito(11.5, weight: 700))
                .foregroundStyle(Palette.inkSoft)
        }
        .gridColumnAlignment(.leading)
    }

    private var masteryCard: some View {
        let stats = StatsQueries.factStats(for: profile)
        return VStack(alignment: .leading, spacing: 10) {
            Text("Mastery by table")
                .font(AppFont.fredoka(18, weight: 700))
                .foregroundStyle(Palette.ink)
            Text("A fact is mastered when its median answer time over the last 10 tries is under 3s with ≥90% first-try accuracy. \(StatsQueries.masteredFactCount(stats: stats)) facts mastered so far.")
                .font(AppFont.nunito(12, weight: 700))
                .foregroundStyle(Palette.inkSoft)
            ForEach(1...12, id: \.self) { table in
                let fraction = StatsQueries.masteryPercent(table: table, stats: stats)
                HStack(spacing: 10) {
                    Text("\(table)s")
                        .font(AppFont.fredoka(14, weight: 600))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 34, alignment: .leading)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color(hex: 0xF0EAF8))
                            Capsule()
                                .fill(fraction >= 1 ? Palette.mint : Palette.sky)
                                .frame(width: max(0, geo.size.width * fraction))
                        }
                        .overlay(Capsule().strokeBorder(Palette.ink.opacity(0.35), lineWidth: 1))
                    }
                    .frame(height: 12)
                    Text("\(Int((fraction * 100).rounded()))%")
                        .font(AppFont.nunito(12, weight: 800))
                        .foregroundStyle(Palette.inkSoft)
                        .frame(width: 42, alignment: .trailing)
                        .monospacedDigit()
                }
            }
        }
        .padding(18)
        .inkCard()
    }

    private var historyCard: some View {
        let recent = profile.runs.sorted { $0.date > $1.date }.prefix(8)
        return VStack(alignment: .leading, spacing: 8) {
            Text("Recent runs")
                .font(AppFont.fredoka(18, weight: 700))
                .foregroundStyle(Palette.ink)
            if recent.isEmpty {
                Text("No runs recorded yet.")
                    .font(AppFont.nunito(13, weight: 700))
                    .foregroundStyle(Palette.inkSoft)
            }
            ForEach(Array(recent)) { run in
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(run.displayName)
                            .font(AppFont.nunito(13.5, weight: 800))
                            .foregroundStyle(Palette.ink)
                        Text(run.date.formatted(.dateTime.day().month().hour().minute()))
                            .font(AppFont.nunito(11, weight: 700))
                            .foregroundStyle(Palette.inkSoft)
                    }
                    Spacer()
                    if run.wasPersonalBest {
                        Text("PB").font(AppFont.nunito(11, weight: 800)).foregroundStyle(Palette.punch)
                    }
                    Text(run.totalSeconds.raceClock)
                        .font(AppFont.fredoka(15, weight: 600))
                        .foregroundStyle(Palette.ink)
                        .monospacedDigit()
                }
                .padding(.vertical, 3)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .inkCard()
    }

    private var exportCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Backup & export")
                .font(AppFont.fredoka(18, weight: 700))
                .foregroundStyle(Palette.ink)
            Text("Export every profile's complete history (runs, per-fact response times, rewards) as JSON — for backup or moving to a new device. Data never leaves this device unless you share this file.")
                .font(AppFont.nunito(12.5, weight: 700))
                .foregroundStyle(Palette.inkSoft)
            if let exportURL {
                ShareLink(item: exportURL) {
                    Label("Share JSON export", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Palette.punch)
            } else {
                Button {
                    exportURL = try? ExportService.exportURL(profiles: profiles)
                } label: {
                    Label("Prepare export", systemImage: "doc.badge.gearshape")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Palette.ink)
            }

            Divider().padding(.vertical, 4)

            Text("Profiles")
                .font(AppFont.fredoka(15, weight: 600))
                .foregroundStyle(Palette.ink)
            ForEach(profiles) { p in
                HStack {
                    Text("\(p.avatar) \(p.name)")
                        .font(AppFont.nunito(14, weight: 800))
                        .foregroundStyle(Palette.ink)
                    Spacer()
                    Button(role: .destructive) {
                        deletingProfile = p
                    } label: {
                        Image(systemName: "trash")
                    }
                    .disabled(profiles.count == 1)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .inkCard()
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Privacy & leaderboards")
                .font(AppFont.fredoka(18, weight: 700))
                .foregroundStyle(Palette.ink)
            Label("Everything is stored on this device only. No accounts, no ads, no tracking, no internet needed.", systemImage: "lock.shield")
            Label("Leaderboard scope: \(LeaderboardServiceHolder.service.scopeDescription)", systemImage: "trophy")
            Label("Online Game Center leaderboards are designed but not enabled in this version. If added later, the switch will live here, behind this gate.", systemImage: "network.slash")
        }
        .font(AppFont.nunito(12.5, weight: 700))
        .foregroundStyle(Palette.inkSoft)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .inkCard()
    }
}
