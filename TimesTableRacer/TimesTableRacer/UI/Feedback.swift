//
//  Feedback.swift
//  TimesTableRacer
//
//  Haptics + sound. Every answer gives layered feedback (icon + motion +
//  colour + haptic + sound) so no signal relies on colour alone. Sounds
//  use the .ambient audio session, which respects the silent switch, and
//  there's an explicit in-app mute as well.
//

import AVFoundation
import SwiftUI

@MainActor
enum Haptics {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let soft = UIImpactFeedbackGenerator(style: .soft)
    private static let notify = UINotificationFeedbackGenerator()

    static func prepare() {
        light.prepare()
        soft.prepare()
        notify.prepare()
    }

    /// The satisfying tick for a correct answer.
    static func tick() { light.impactOccurred(intensity: 0.8) }

    /// Soft double-tap for a wrong answer — deliberately gentle.
    static func wobble() {
        soft.impactOccurred(intensity: 0.6)
        Task {
            try? await Task.sleep(nanoseconds: 120_000_000)
            soft.impactOccurred(intensity: 0.4)
        }
    }

    static func tap() { soft.impactOccurred(intensity: 0.5) }
    static func celebrate() { notify.notificationOccurred(.success) }
}

/// Preloaded AVAudioPlayers for the synthesized effect bank in
/// Resources/Sounds. All tiny WAVs, all played locally.
@MainActor
final class SoundPlayer {
    static let shared = SoundPlayer()

    enum Effect: String, CaseIterable {
        case pop, wobble, reveal, fire, fanfare, buy
    }

    /// In-app mute toggle (the silent switch is honoured independently
    /// via the .ambient session category).
    static var isMuted: Bool {
        get { UserDefaults.standard.bool(forKey: "soundMuted") }
        set { UserDefaults.standard.set(newValue, forKey: "soundMuted") }
    }

    private var players: [Effect: AVAudioPlayer] = [:]

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        for effect in Effect.allCases {
            guard let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav"),
                  let player = try? AVAudioPlayer(contentsOf: url) else { continue }
            player.prepareToPlay()
            players[effect] = player
        }
    }

    func play(_ effect: Effect) {
        guard !Self.isMuted, let player = players[effect] else { return }
        player.currentTime = 0
        player.play()
    }
}
