//
//  HomeView.swift
//  TimesTableRacer
//
//  The hub: header with racer + tokens + streak, the four game modes,
//  and doors to Progress, Shop, Joke Album, Family Race and Parent Corner.
//

import SwiftData
import SwiftUI

struct HomeView: View {
    @Bindable var profile: PlayerProfile

    @State private var activeGame: ActiveGame?
    @State private var showingSwitcher = false
    @State private var showingGridSizes = false
    @State private var showingTablePicker = false
    @State private var muted = SoundPlayer.isMuted

    struct ActiveGame: Identifiable {
        let id = UUID()
        let config: GameConfig
    }

    private var streak: Int {
        GameResultRecorder.streakLength(playedDayKeys: profile.playedDayKeys, endingAt: .now)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    modeCards
                    doorGrid
                }
                .padding(18)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .background(SunnyBackground())
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $showingSwitcher) { ProfileSwitcherView() }
        .fullScreenCover(item: $activeGame) { game in
            GameSessionView(config: game.config, profile: profile) {
                activeGame = nil
            }
        }
        .confirmationDialog("Grid size", isPresented: $showingGridSizes, titleVisibility: .visible) {
            ForEach([6, 10, 12], id: \.self) { size in
                Button("\(size) × \(size)  (\(size * size) answers)") {
                    start(.gridSprint(size: size))
                }
            }
        }
        .sheet(isPresented: $showingTablePicker) {
            TablePickerSheet { table in
                showingTablePicker = false
                start(.singleTable(table))
            }
            .presentationDetents([.medium])
        }
    }

    private func start(_ config: GameConfig) {
        activeGame = ActiveGame(config: config)
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                showingSwitcher = true
            } label: {
                HStack(spacing: 10) {
                    Text(profile.avatar)
                        .font(.system(size: 34))
                        .frame(width: 52, height: 52)
                        .background(Circle().fill(.white).overlay(Circle().strokeBorder(Palette.ink, lineWidth: 2.5)))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(profile.name)
                            .font(AppFont.fredoka(20, weight: 700))
                            .foregroundStyle(Palette.ink)
                        Text("Tap to switch racer")
                            .font(AppFont.nunito(11, weight: 700))
                            .foregroundStyle(Palette.inkSoft)
                    }
                }
            }
            .accessibilityLabel("Racer \(profile.name). Switch racer")

            Spacer()

            HStack(spacing: 8) {
                statChip("🪙", "\(profile.tokens)", tint: Palette.sun)
                statChip("🔥", "\(streak)", tint: Palette.bubblegum)
                Button {
                    muted.toggle()
                    SoundPlayer.isMuted = muted
                    if !muted { SoundPlayer.shared.play(.pop) }
                } label: {
                    Image(systemName: muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(.white).overlay(Circle().strokeBorder(Palette.ink, lineWidth: 2)))
                }
                .accessibilityLabel(muted ? "Unmute sounds" : "Mute sounds")
            }
        }
    }

    private func statChip(_ emoji: String, _ value: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Text(emoji).font(.system(size: 14))
            Text(value)
                .font(AppFont.fredoka(15, weight: 600))
                .foregroundStyle(Palette.ink)
        }
        .padding(.horizontal, 11)
        .frame(height: 38)
        .background(Capsule().fill(tint.opacity(0.35)).overlay(Capsule().strokeBorder(Palette.ink, lineWidth: 2)))
    }

    // MARK: - Modes

    private var modeCards: some View {
        VStack(spacing: 14) {
            modeCard(.gridSprint, fill: Palette.sun) { showingGridSizes = true }
            modeCard(.singleTable, fill: Palette.sky) { showingTablePicker = true }
            modeCard(.trickyTwelve, fill: Palette.grape) { start(.trickyTwelve()) }
            modeCard(.dailyRace, fill: Palette.mint, footer: dailyFooter) { start(.dailyRace()) }
        }
    }

    private var dailyFooter: String? {
        let entries = profile.runs.filter { $0.mode == .dailyRace && $0.dayKey == DayKey.from() }
        guard let best = entries.map(\.totalSeconds).min() else { return nil }
        return "Today: \(best.raceClock) — can you beat it?"
    }

    private func modeCard(_ mode: GameMode, fill: Color, footer: String? = nil,
                          action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 0) {
                RainbowStrip()
                HStack(spacing: 14) {
                    Text(mode.emoji)
                        .font(.system(size: 40))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(mode.title)
                            .font(AppFont.fredoka(21, weight: 700))
                            .foregroundStyle(Palette.ink)
                        Text(footer ?? mode.blurb)
                            .font(AppFont.nunito(13.5, weight: 800))
                            .foregroundStyle(Palette.inkSoft)
                            .multilineTextAlignment(.leading)
                        if let best = bestLine(for: mode) {
                            Text(best)
                                .font(AppFont.nunito(12, weight: 800))
                                .foregroundStyle(Palette.punch)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Palette.ink.opacity(0.7))
                }
                .padding(16)
            }
            .background(fill.opacity(0.28))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .inkCard(fill: .white, cornerRadius: 24)
        }
        .accessibilityLabel("\(mode.title). \(mode.blurb)")
    }

    private func bestLine(for mode: GameMode) -> String? {
        let keys: [String]
        switch mode {
        case .gridSprint: keys = [6, 10, 12].map { "gridSprint-\($0)" }
        case .singleTable: keys = (1...12).map { "singleTable-\($0)" }
        case .trickyTwelve: keys = ["trickyTwelve"]
        case .dailyRace: return nil
        }
        let bests = keys.compactMap { key in
            StatsQueries.bestRun(for: profile, modeKey: key).map { (key, $0.totalSeconds) }
        }
        guard let fastest = bests.min(by: { $0.1 < $1.1 }) else { return nil }
        return "⏱️ Best: \(fastest.1.raceClock)"
    }

    // MARK: - Doors

    private var doorGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
            door("📈", "My Progress", Palette.sky) { ProgressScreen(profile: profile) }
            door("🛍️", "Reward Shop", Palette.bubblegum) { ShopView(profile: profile) }
            door("😂", "Joke Album", Palette.sun) { JokeAlbumView(profile: profile) }
            door("🏆", "Family Race", Palette.mint) { LeaderboardView(currentProfile: profile) }
            door("🔒", "Parent Corner", Palette.grape) { ParentCornerView(currentProfile: profile) }
        }
    }

    private func door<Destination: View>(_ emoji: String, _ title: String, _ tint: Color,
                                         @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink {
            destination()
        } label: {
            VStack(spacing: 6) {
                Text(emoji).font(.system(size: 30))
                Text(title)
                    .font(AppFont.fredoka(15, weight: 600))
                    .foregroundStyle(Palette.ink)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .inkCard(fill: tint.opacity(0.3), cornerRadius: 20)
        }
        .accessibilityLabel(title)
    }
}

/// Pick which table to sprint (1–12).
private struct TablePickerSheet: View {
    var onPick: (Int) -> Void

    var body: some View {
        ZStack {
            SunnyBackground()
            VStack(spacing: 16) {
                Text("Which table?")
                    .font(AppFont.fredoka(22, weight: 700))
                    .foregroundStyle(Palette.ink)
                    .padding(.top, 22)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                    ForEach(1...12, id: \.self) { table in
                        Button {
                            Haptics.tap()
                            onPick(table)
                        } label: {
                            Text("\(table)s")
                                .font(AppFont.fredoka(20, weight: 600))
                                .foregroundStyle(Palette.ink)
                                .frame(maxWidth: .infinity)
                                .frame(height: 58)
                                .inkCard(fill: Palette.rainbow[table % 5].opacity(0.35), cornerRadius: 16)
                        }
                        .accessibilityLabel("\(table) times table")
                    }
                }
                .padding(.horizontal, 20)
                Spacer()
            }
        }
    }
}
