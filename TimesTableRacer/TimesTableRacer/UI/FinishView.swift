//
//  FinishView.swift
//  TimesTableRacer
//
//  The finish line: time, accuracy, token breakdown, PB celebration with
//  confetti, new badges, and the collectible joke card reveal. There is no
//  "game over" anywhere — only times to beat.
//

import SwiftUI

struct FinishView: View {
    let summary: RunSummary
    let profile: PlayerProfile
    let onRaceAgain: () -> Void
    let onHome: () -> Void

    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 16) {
                    headline
                    timeCard
                    tokensCard
                    if !summary.newBadges.isEmpty {
                        badgesCard
                    }
                    if let joke = summary.revealedJoke {
                        JokeCardReveal(joke: joke, collectedCount: profile.collectedJokeIDs.count)
                    }
                    buttons
                }
                .padding(18)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            if summary.isPersonalBest {
                ConfettiView(style: ConfettiCatalog.style(id: profile.selectedConfettiID))
            }
        }
    }

    private var headline: some View {
        VStack(spacing: 6) {
            Text(summary.isPersonalBest ? "🎉" : "🏁")
                .font(.system(size: 64))
            Text(summary.isPersonalBest ? "NEW PERSONAL BEST!" : "Finished!")
                .font(AppFont.fredoka(30, weight: 700))
                .foregroundStyle(Palette.ink)
            Text(summary.result.config.displayName)
                .font(AppFont.nunito(15, weight: 800))
                .foregroundStyle(Palette.inkSoft)
        }
        .padding(.top, 24)
    }

    private var timeCard: some View {
        VStack(spacing: 10) {
            Text(summary.result.totalSeconds.raceClock)
                .font(AppFont.fredoka(52, weight: 700))
                .foregroundStyle(Palette.ink)
                .monospacedDigit()

            comparisonLine

            HStack(spacing: 18) {
                statBlock("🎯", "\(Int((summary.result.accuracy * 100).rounded()))%", "accuracy")
                statBlock("⏱️", "+\(Int(summary.result.penaltySeconds))s", "penalties")
                statBlock("🔥", "\(summary.result.bestStreak)", "best streak")
                statBlock("📆", "\(summary.streakLength)", "day streak")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .inkCard()
    }

    @ViewBuilder
    private var comparisonLine: some View {
        if let previous = summary.previousBest {
            let delta = summary.result.totalSeconds - previous
            if summary.isPersonalBest {
                Label("\((-delta).raceClock) faster than your old best!", systemImage: "hare.fill")
                    .font(AppFont.nunito(15, weight: 800))
                    .foregroundStyle(Color(hex: 0x2C8A5A))
            } else {
                Label("Your best is \(previous.raceClock) — only \(delta.raceClock) away!",
                      systemImage: "flag.checkered")
                    .font(AppFont.nunito(15, weight: 800))
                    .foregroundStyle(Palette.inkSoft)
            }
        } else {
            Label("First race — that's your time to beat!", systemImage: "flag.checkered")
                .font(AppFont.nunito(15, weight: 800))
                .foregroundStyle(Palette.inkSoft)
        }
    }

    private func statBlock(_ emoji: String, _ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(emoji).font(.system(size: 18))
            Text(value)
                .font(AppFont.fredoka(17, weight: 700))
                .foregroundStyle(Palette.ink)
            Text(label)
                .font(AppFont.nunito(10.5, weight: 700))
                .foregroundStyle(Palette.inkSoft)
        }
    }

    private var tokensCard: some View {
        VStack(spacing: 8) {
            HStack {
                Text("🪙 Tokens earned")
                    .font(AppFont.fredoka(18, weight: 700))
                Spacer()
                Text("+\(summary.tokens.total)")
                    .font(AppFont.fredoka(24, weight: 700))
            }
            .foregroundStyle(Palette.ink)

            tokenRow("Correct answers", summary.tokens.answers)
            tokenRow("New personal best!", summary.tokens.personalBest)
            tokenRow("100% accuracy!", summary.tokens.perfect)
            tokenRow("Daily streak", summary.tokens.dailyStreak)
            tokenRow("New badges", summary.tokens.badges)

            Divider()
            HStack {
                Text("Your balance")
                Spacer()
                Text("🪙 \(profile.tokens)")
            }
            .font(AppFont.nunito(14, weight: 800))
            .foregroundStyle(Palette.inkSoft)
        }
        .padding(18)
        .inkCard(fill: Palette.headerFill)
    }

    @ViewBuilder
    private func tokenRow(_ label: String, _ amount: Int) -> some View {
        if amount > 0 {
            HStack {
                Text(label)
                Spacer()
                Text("+\(amount)")
            }
            .font(AppFont.nunito(14, weight: 800))
            .foregroundStyle(Palette.ink.opacity(0.8))
        }
    }

    private var badgesCard: some View {
        VStack(spacing: 10) {
            Text("🏅 New badges!")
                .font(AppFont.fredoka(18, weight: 700))
                .foregroundStyle(Palette.ink)
            ForEach(summary.newBadges) { badge in
                HStack(spacing: 12) {
                    Text(badge.emoji).font(.system(size: 30))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(badge.name)
                            .font(AppFont.fredoka(16, weight: 600))
                            .foregroundStyle(Palette.ink)
                        Text(badge.detail)
                            .font(AppFont.nunito(12, weight: 700))
                            .foregroundStyle(Palette.inkSoft)
                    }
                    Spacer()
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .inkCard(fill: Palette.mint.opacity(0.25))
    }

    private var buttons: some View {
        VStack(spacing: 12) {
            Button("🔁 Race again!") { onRaceAgain() }
                .buttonStyle(CandyButtonStyle(fill: Palette.sun))
            Button("🏠 Home") { onHome() }
                .buttonStyle(CandyButtonStyle(fill: Palette.sky))
        }
        .padding(.bottom, 24)
    }
}

/// The collectible sticker-style joke card, revealed with a tap-to-flip.
struct JokeCardReveal: View {
    let joke: Joke
    let collectedCount: Int

    @State private var flipped = false

    var body: some View {
        VStack(spacing: 8) {
            Text("😂 New joke card!")
                .font(AppFont.fredoka(18, weight: 700))
                .foregroundStyle(Palette.ink)

            ZStack {
                cardBack.opacity(flipped ? 0 : 1)
                cardFront
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                    .opacity(flipped ? 1 : 0)
            }
            .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
            .onTapGesture {
                withAnimation(.spring(duration: 0.5)) { flipped.toggle() }
                Haptics.tap()
            }
            .accessibilityLabel(flipped
                ? "\(joke.setup) \(joke.punchline)"
                : "New joke card. Tap to flip")

            Text("Collected \(collectedCount) of \(JokeBank.all.count)")
                .font(AppFont.nunito(12.5, weight: 800))
                .foregroundStyle(Palette.inkSoft)
        }
    }

    private var cardBack: some View {
        VStack(spacing: 8) {
            Text("🃏").font(.system(size: 44))
            Text("Tap to flip!")
                .font(AppFont.fredoka(16, weight: 600))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 150)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Palette.punch)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Palette.ink, lineWidth: 3)
                )
        )
    }

    private var cardFront: some View {
        VStack(spacing: 10) {
            Text("Joke #\(joke.id + 1)")
                .font(AppFont.nunito(11, weight: 800))
                .foregroundStyle(Palette.inkSoft)
            Text(joke.setup)
                .font(AppFont.fredoka(16, weight: 600))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
            Text(joke.punchline)
                .font(AppFont.nunito(15, weight: 800))
                .foregroundStyle(Palette.punch)
                .multilineTextAlignment(.center)
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .frame(height: 150)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.white)
                .overlay(
                    VStack {
                        RainbowStrip(height: 5)
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                            .padding(.horizontal, 14)
                            .padding(.top, 8)
                        Spacer()
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Palette.ink, lineWidth: 3)
                )
        )
    }
}
