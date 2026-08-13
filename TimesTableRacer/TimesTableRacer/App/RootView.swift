//
//  RootView.swift
//  TimesTableRacer
//

import SwiftData
import SwiftUI

struct RootView: View {
    @Query(sort: \PlayerProfile.createdAt) private var profiles: [PlayerProfile]
    @AppStorage("selectedProfileID") private var selectedProfileID = ""

    private var selectedProfile: PlayerProfile? {
        profiles.first { $0.id.uuidString == selectedProfileID } ?? profiles.first
    }

    var body: some View {
        ZStack {
            SunnyBackground()
            if let profile = selectedProfile {
                HomeView(profile: profile)
                    .id(profile.id)   // rebuild cleanly when switching racers
            } else {
                WelcomeView()
            }
        }
        .preferredColorScheme(.light)
        .onAppear { Haptics.prepare() }
    }
}

/// First launch: create the first racer profile.
private struct WelcomeView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    Text("🏁")
                        .font(.system(size: 76))
                    Text("Times Table Racer")
                        .font(AppFont.fredoka(34, weight: 700))
                        .foregroundStyle(Palette.ink)
                    Text("Race the clock. Beat your best. Collect all 300 jokes!")
                        .font(AppFont.nunito(16, weight: 800))
                        .foregroundStyle(Palette.inkSoft)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 60)

                ProfileCreatorView(title: "Who's racing?")
                    .padding(.horizontal)
            }
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
    }
}
