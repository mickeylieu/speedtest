//
//  ShopView.swift
//  TimesTableRacer
//
//  The Reward Shop: mascots, grid themes, confetti styles and Joke Packs.
//

import SwiftData
import SwiftUI

struct ShopView: View {
    @Bindable var profile: PlayerProfile
    @Environment(\.modelContext) private var context

    @State private var packJokes: [Joke] = []
    @State private var showingPack = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                balanceHeader
                jokePackSection
                section("🎭 Mascots", items: ShopCatalog.avatars) { item in
                    avatarCard(item)
                }
                themeSection
                confettiSection
            }
            .padding(18)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(SunnyBackground())
        .navigationTitle("Reward Shop")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPack) {
            JokePackSheet(jokes: packJokes)
                .presentationDetents([.medium, .large])
        }
    }

    private var balanceHeader: some View {
        HStack {
            Text("Your tokens")
                .font(AppFont.fredoka(18, weight: 700))
                .foregroundStyle(Palette.ink)
            Spacer()
            Text("🪙 \(profile.tokens)")
                .font(AppFont.fredoka(24, weight: 700))
                .foregroundStyle(Palette.ink)
        }
        .padding(16)
        .inkCard(fill: Palette.headerFill, cornerRadius: 20)
    }

    // MARK: - Purchasing

    private func canAfford(_ price: Int) -> Bool { profile.tokens >= price }

    private func spend(_ price: Int) {
        profile.tokens -= price
        try? context.save()
        Haptics.celebrate()
        SoundPlayer.shared.play(.buy)
    }

    // MARK: - Joke pack

    private var jokePackSection: some View {
        let item = ShopCatalog.jokePack
        let remaining = JokeBank.all.count - profile.collectedJokeIDs.count
        return HStack(spacing: 14) {
            Text(item.emoji).font(.system(size: 40))
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(AppFont.fredoka(17, weight: 700))
                    .foregroundStyle(Palette.ink)
                Text(remaining > 0 ? item.detail : "All \(JokeBank.all.count) jokes collected. Wow!")
                    .font(AppFont.nunito(12.5, weight: 700))
                    .foregroundStyle(Palette.inkSoft)
            }
            Spacer()
            if remaining > 0 {
                buyButton(price: item.price) { buyJokePack() }
            } else {
                ownedTag
            }
        }
        .padding(16)
        .inkCard(cornerRadius: 20)
    }

    private func buyJokePack() {
        let uncollected = JokeBank.all.map(\.id).filter { !profile.collectedJokeIDs.contains($0) }
        guard !uncollected.isEmpty else { return }
        spend(ShopCatalog.jokePack.price)
        let picks = Array(uncollected.shuffled().prefix(ShopCatalog.jokePackSize))
        profile.collectedJokeIDs.append(contentsOf: picks)
        try? context.save()
        packJokes = picks.map { JokeBank.all[$0] }
        showingPack = true
    }

    // MARK: - Avatars

    private func section<Content: View>(_ title: String, items: [ShopItem],
                                        @ViewBuilder card: @escaping (ShopItem) -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(AppFont.fredoka(19, weight: 700))
                .foregroundStyle(Palette.ink)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
                ForEach(items) { card($0) }
            }
        }
    }

    private func avatarCard(_ item: ShopItem) -> some View {
        let owned = profile.ownedAvatars.contains(item.emoji)
        let active = profile.avatar == item.emoji
        return VStack(spacing: 6) {
            Text(item.emoji).font(.system(size: 34))
            if active {
                usingTag
            } else if owned {
                useButton { profile.avatar = item.emoji; try? context.save(); Haptics.tap() }
            } else {
                buyButton(price: item.price) {
                    spend(item.price)
                    profile.ownedAvatars.append(item.emoji)
                    profile.avatar = item.emoji
                    try? context.save()
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .inkCard(fill: active ? Palette.sun.opacity(0.4) : .white, cornerRadius: 18)
    }

    // MARK: - Themes

    private var themeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("🎨 Grid themes")
                .font(AppFont.fredoka(19, weight: 700))
                .foregroundStyle(Palette.ink)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                ForEach(GridThemeCatalog.all) { theme in
                    themeCard(theme)
                }
            }
        }
    }

    private func themeCard(_ theme: GridTheme) -> some View {
        let owned = profile.ownedThemeIDs.contains(theme.id)
        let active = profile.selectedThemeID == theme.id
        return VStack(spacing: 8) {
            HStack(spacing: 3) {
                ForEach(0..<4, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(i == 1 ? theme.cellCorrect : (theme.rainbowCells
                            ? GridThemeCatalog.rainbowCycle[i % GridThemeCatalog.rainbowCycle.count]
                            : theme.cellPending))
                        .frame(height: 22)
                        .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(theme.line, lineWidth: 1))
                }
            }
            .padding(6)
            .background(RoundedRectangle(cornerRadius: 8).fill(theme.board))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Palette.ink.opacity(0.5), lineWidth: 1.5))

            Text("\(theme.emoji) \(theme.name)")
                .font(AppFont.fredoka(15, weight: 600))
                .foregroundStyle(Palette.ink)

            if active {
                usingTag
            } else if owned {
                useButton { profile.selectedThemeID = theme.id; try? context.save(); Haptics.tap() }
            } else {
                buyButton(price: ShopCatalog.themePrice) {
                    spend(ShopCatalog.themePrice)
                    profile.ownedThemeIDs.append(theme.id)
                    profile.selectedThemeID = theme.id
                    try? context.save()
                }
            }
        }
        .padding(12)
        .inkCard(fill: active ? Palette.sun.opacity(0.35) : .white, cornerRadius: 18)
    }

    // MARK: - Confetti

    private var confettiSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("🎊 Confetti styles")
                .font(AppFont.fredoka(19, weight: 700))
                .foregroundStyle(Palette.ink)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                ForEach(ConfettiCatalog.all) { style in
                    confettiCard(style)
                }
            }
        }
    }

    private func confettiCard(_ style: ConfettiCatalog.Style) -> some View {
        let owned = profile.ownedConfettiIDs.contains(style.id)
        let active = profile.selectedConfettiID == style.id
        return VStack(spacing: 8) {
            Text(style.pieces.isEmpty ? "🎊" : style.pieces.joined())
                .font(.system(size: 22))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(style.name)
                .font(AppFont.fredoka(15, weight: 600))
                .foregroundStyle(Palette.ink)
            if active {
                usingTag
            } else if owned {
                useButton { profile.selectedConfettiID = style.id; try? context.save(); Haptics.tap() }
            } else {
                buyButton(price: ShopCatalog.confettiPrice) {
                    spend(ShopCatalog.confettiPrice)
                    profile.ownedConfettiIDs.append(style.id)
                    profile.selectedConfettiID = style.id
                    try? context.save()
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .inkCard(fill: active ? Palette.sun.opacity(0.35) : .white, cornerRadius: 18)
    }

    // MARK: - Small controls

    private func buyButton(price: Int, action: @escaping () -> Void) -> some View {
        Button {
            action()
        } label: {
            Text("🪙 \(price)")
        }
        .buttonStyle(CandyButtonStyle(fill: canAfford(price) ? Palette.mint : Color(hex: 0xE5E0EE), compact: true))
        .disabled(!canAfford(price))
        .accessibilityLabel("Buy for \(price) tokens")
    }

    private func useButton(action: @escaping () -> Void) -> some View {
        Button("Use", action: action)
            .buttonStyle(CandyButtonStyle(fill: Palette.sky, compact: true))
    }

    private var usingTag: some View {
        Label("Using", systemImage: "checkmark")
            .font(AppFont.nunito(12.5, weight: 800))
            .foregroundStyle(Color(hex: 0x2C8A5A))
    }

    private var ownedTag: some View {
        Label("Done!", systemImage: "checkmark")
            .font(AppFont.nunito(12.5, weight: 800))
            .foregroundStyle(Color(hex: 0x2C8A5A))
    }
}

/// Shows the jokes revealed by a freshly bought Joke Pack.
private struct JokePackSheet: View {
    let jokes: [Joke]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            SunnyBackground()
            ScrollView {
                VStack(spacing: 14) {
                    Text("🃏 Your new jokes!")
                        .font(AppFont.fredoka(22, weight: 700))
                        .foregroundStyle(Palette.ink)
                        .padding(.top, 24)
                    ForEach(jokes) { joke in
                        VStack(spacing: 6) {
                            Text(joke.setup)
                                .font(AppFont.fredoka(16, weight: 600))
                                .foregroundStyle(Palette.ink)
                            Text(joke.punchline)
                                .font(AppFont.nunito(15, weight: 800))
                                .foregroundStyle(Palette.punch)
                        }
                        .multilineTextAlignment(.center)
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .inkCard(cornerRadius: 18)
                    }
                    Button("😂 Nice!") { dismiss() }
                        .buttonStyle(CandyButtonStyle(fill: Palette.sun))
                        .padding(.top, 6)
                }
                .padding(20)
            }
        }
    }
}
