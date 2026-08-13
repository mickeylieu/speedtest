//
//  TimesTableRacerApp.swift
//  TimesTableRacer
//
//  Fully offline, on-device only: SwiftData store, no network calls,
//  no analytics, no third-party SDKs (App Store Kids category).
//

import SwiftData
import SwiftUI

@main
struct TimesTableRacerApp: App {
    let container: ModelContainer

    init() {
        FontLoader.registerAll()
        do {
            container = try ModelContainer(
                for: PlayerProfile.self, RunRecord.self, FactAttempt.self
            )
        } catch {
            // A corrupt store on a kids' device is better reset than crash-looping.
            fatalError("Could not create SwiftData container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}
