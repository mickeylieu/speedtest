//
//  ConfettiView.swift
//  TimesTableRacer
//
//  Canvas-based confetti rain — no particle frameworks, 60fps, and the
//  style (classic palette / stars / hearts / party zoo) is a shop unlock.
//

import SwiftUI

struct ConfettiView: View {
    let style: ConfettiCatalog.Style
    var duration: TimeInterval = 4.5

    private struct Particle {
        let x: Double          // 0...1 across the width
        let delay: Double
        let speed: Double      // screen-heights per second
        let drift: Double      // horizontal sway amplitude
        let swayFreq: Double
        let spin: Double       // rotations per second
        let size: Double
        let variant: Int
    }

    @State private var startDate = Date()
    @State private var particles: [Particle] = []

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSince(startDate)
                guard t < duration else { return }
                for particle in particles {
                    let life = t - particle.delay
                    guard life > 0 else { continue }
                    let y = life * particle.speed * size.height - 30
                    guard y < size.height + 40 else { continue }
                    let x = particle.x * size.width
                        + sin(life * particle.swayFreq) * particle.drift
                    let angle = Angle.degrees(life * particle.spin * 360)

                    context.drawLayer { layer in
                        layer.translateBy(x: x, y: y)
                        layer.rotate(by: angle)
                        if style.pieces.isEmpty {
                            let color = Palette.rainbow[particle.variant % Palette.rainbow.count]
                            let rect = CGRect(x: -particle.size / 2, y: -particle.size / 3.2,
                                              width: particle.size, height: particle.size / 1.6)
                            layer.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(color))
                        } else {
                            let piece = style.pieces[particle.variant % style.pieces.count]
                            layer.draw(
                                Text(piece).font(.system(size: particle.size * 1.4)),
                                at: .zero
                            )
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
        .onAppear {
            startDate = Date()
            particles = (0..<90).map { _ in
                Particle(
                    x: .random(in: 0...1),
                    delay: .random(in: 0...1.2),
                    speed: .random(in: 0.25...0.55),
                    drift: .random(in: 10...42),
                    swayFreq: .random(in: 1.5...3.5),
                    spin: .random(in: 0.4...1.4),
                    size: .random(in: 9...16),
                    variant: .random(in: 0...1000)
                )
            }
        }
        .accessibilityHidden(true)
    }
}
