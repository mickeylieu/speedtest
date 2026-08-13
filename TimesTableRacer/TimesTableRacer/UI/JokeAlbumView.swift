//
//  JokeAlbumView.swift
//  TimesTableRacer
//
//  The collectible joke album: 300 sticker-style cards, revealed one per
//  run (or via Joke Packs). Tap a collected card to read it big.
//

import SwiftUI

struct JokeAlbumView: View {
    let profile: PlayerProfile

    @State private var selectedJoke: Joke?

    private var collected: Set<Int> { Set(profile.collectedJokeIDs) }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                progressHeader
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 8)], spacing: 8) {
                    ForEach(JokeBank.all) { joke in
                        card(for: joke)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(SunnyBackground())
        .navigationTitle("Joke Album")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $selectedJoke) { joke in
            BigJokeCard(joke: joke)
                .presentationDetents([.medium])
        }
    }

    private var progressHeader: some View {
        VStack(spacing: 8) {
            Text("😂 \(collected.count) of \(JokeBank.all.count) collected")
                .font(AppFont.fredoka(19, weight: 700))
                .foregroundStyle(Palette.ink)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(hex: 0xF0EAF8))
                    Capsule()
                        .fill(Palette.mint)
                        .frame(width: geo.size.width * CGFloat(collected.count) / CGFloat(JokeBank.all.count))
                }
                .overlay(Capsule().strokeBorder(Palette.ink, lineWidth: 2))
            }
            .frame(height: 16)
            Text("Finish a race to reveal a new card!")
                .font(AppFont.nunito(12.5, weight: 700))
                .foregroundStyle(Palette.inkSoft)
        }
        .padding(16)
        .inkCard(cornerRadius: 20)
    }

    @ViewBuilder
    private func card(for joke: Joke) -> some View {
        if collected.contains(joke.id) {
            Button {
                selectedJoke = joke
                Haptics.tap()
            } label: {
                VStack(spacing: 4) {
                    Text("#\(joke.id + 1)")
                        .font(AppFont.nunito(9.5, weight: 800))
                        .foregroundStyle(Palette.inkSoft)
                    Text(joke.setup)
                        .font(AppFont.nunito(10, weight: 800))
                        .foregroundStyle(Palette.ink)
                        .lineLimit(3)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.8)
                }
                .padding(6)
                .frame(maxWidth: .infinity)
                .frame(height: 76)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(.white)
                        .overlay(alignment: .top) {
                            RainbowStrip(height: 3)
                                .clipShape(Capsule())
                                .padding(.horizontal, 8)
                                .padding(.top, 3)
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Palette.ink, lineWidth: 2)
                        )
                )
            }
            .accessibilityLabel("Joke number \(joke.id + 1): \(joke.setup)")
        } else {
            VStack {
                Text("❓")
                    .font(.system(size: 22))
                Text("#\(joke.id + 1)")
                    .font(AppFont.nunito(9.5, weight: 800))
                    .foregroundStyle(Palette.inkSoft.opacity(0.7))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 76)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(hex: 0xF0EAF8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Palette.paperLine, style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                    )
            )
            .accessibilityLabel("Joke number \(joke.id + 1), not collected yet")
        }
    }
}

private struct BigJokeCard: View {
    let joke: Joke
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            SunnyBackground()
            VStack(spacing: 18) {
                Text("Joke #\(joke.id + 1)")
                    .font(AppFont.nunito(13, weight: 800))
                    .foregroundStyle(Palette.inkSoft)
                Text(joke.setup)
                    .font(AppFont.fredoka(24, weight: 700))
                    .foregroundStyle(Palette.ink)
                Text(joke.punchline)
                    .font(AppFont.nunito(20, weight: 800))
                    .foregroundStyle(Palette.punch)
                Button("😂 Ha!") { dismiss() }
                    .buttonStyle(CandyButtonStyle(fill: Palette.sun, compact: true))
            }
            .multilineTextAlignment(.center)
            .padding(28)
        }
    }
}
