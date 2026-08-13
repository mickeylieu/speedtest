//
//  ProfileViews.swift
//  TimesTableRacer
//
//  Local profiles: name + avatar emoji, no accounts, no sign-in. Built
//  for siblings — and for parents who want to race their kids.
//

import SwiftData
import SwiftUI

struct ProfileCreatorView: View {
    var title: String
    var onCreated: (() -> Void)?

    @Environment(\.modelContext) private var context
    @AppStorage("selectedProfileID") private var selectedProfileID = ""
    @State private var name = ""
    @State private var avatar = Mascots.starters[0]
    @FocusState private var nameFocused: Bool

    var body: some View {
        VStack(spacing: 18) {
            Text(title)
                .font(AppFont.fredoka(22, weight: 700))
                .foregroundStyle(Palette.ink)

            TextField("Your name", text: $name)
                .font(AppFont.nunito(18, weight: 800))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .focused($nameFocused)
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(hex: 0xFBF7FF))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(nameFocused ? Palette.sky : Palette.ink, lineWidth: 2.5)
                        )
                )

            VStack(spacing: 8) {
                Text("Pick your mascot")
                    .font(AppFont.fredoka(15))
                    .foregroundStyle(Palette.inkSoft)
                HStack(spacing: 10) {
                    ForEach(Mascots.starters, id: \.self) { emoji in
                        Button {
                            avatar = emoji
                            Haptics.tap()
                        } label: {
                            Text(emoji)
                                .font(.system(size: 32))
                                .frame(width: 54, height: 54)
                                .background(
                                    Circle()
                                        .fill(avatar == emoji ? Palette.sun : .white)
                                        .overlay(
                                            Circle().strokeBorder(
                                                Palette.ink,
                                                lineWidth: avatar == emoji ? 3 : 1.5
                                            )
                                        )
                                )
                                .scaleEffect(avatar == emoji ? 1.1 : 1.0)
                        }
                        .accessibilityLabel("Mascot \(emoji)")
                        .accessibilityAddTraits(avatar == emoji ? .isSelected : [])
                    }
                }
                Text("More mascots are waiting in the Reward Shop!")
                    .font(AppFont.nunito(12, weight: 700))
                    .foregroundStyle(Palette.inkSoft)
            }

            Button("🏁 Let's race!") {
                createProfile()
            }
            .buttonStyle(CandyButtonStyle(fill: Palette.sun))
            .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            .opacity(name.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)
        }
        .padding(22)
        .inkCard()
        .animation(.spring(duration: 0.25), value: avatar)
    }

    private func createProfile() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        let profile = PlayerProfile(name: trimmed, avatar: avatar)
        context.insert(profile)
        try? context.save()
        selectedProfileID = profile.id.uuidString
        Haptics.celebrate()
        onCreated?()
    }
}

/// Switch between family members, or add a new one.
struct ProfileSwitcherView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \PlayerProfile.createdAt) private var profiles: [PlayerProfile]
    @AppStorage("selectedProfileID") private var selectedProfileID = ""
    @State private var creating = false

    var body: some View {
        NavigationStack {
            ZStack {
                SunnyBackground()
                ScrollView {
                    VStack(spacing: 14) {
                        ForEach(profiles) { profile in
                            Button {
                                selectedProfileID = profile.id.uuidString
                                Haptics.tap()
                                dismiss()
                            } label: {
                                HStack(spacing: 14) {
                                    Text(profile.avatar).font(.system(size: 36))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(profile.name)
                                            .font(AppFont.fredoka(19, weight: 600))
                                            .foregroundStyle(Palette.ink)
                                        Text("🪙 \(profile.tokens)   😂 \(profile.collectedJokeIDs.count)/\(JokeBank.all.count)")
                                            .font(AppFont.nunito(13, weight: 700))
                                            .foregroundStyle(Palette.inkSoft)
                                    }
                                    Spacer()
                                    if profile.id.uuidString == selectedProfileID {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.title2)
                                            .foregroundStyle(Palette.mint)
                                    }
                                }
                                .padding(16)
                                .inkCard(cornerRadius: 20)
                            }
                            .accessibilityLabel("Switch to \(profile.name)")
                        }

                        if creating {
                            ProfileCreatorView(title: "New racer") {
                                creating = false
                                dismiss()
                            }
                        } else {
                            Button("➕ Add a racer") { creating = true }
                                .buttonStyle(CandyButtonStyle(fill: Palette.mint))
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: 520)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Racers")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(AppFont.fredoka(16))
                        .tint(Palette.ink)
                }
            }
        }
    }
}
