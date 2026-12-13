//
//  CelebrationBurst.swift
//  HydroBariOS
//
//  La gerbe de l'objectif atteint : 24 gouttelettes qui partent du centre de
//  la vue, retombent sous la gravité et s'éteignent en 1,2 s. La vue se
//  centre sur l'anneau ; hors fête, elle ne rend rien et rien ne tourne.
//  Avec « Réduire les animations », pas de gerbe (le retour haptique reste
//  déclenché par l'écran).
//

import SwiftUI

struct CelebrationBurst: View {
    let trigger: Int

    static let duration: TimeInterval = 1.2
    private static let count = 24
    private static let gravity: CGFloat = 600

    @State private var start: Date?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(trigger: Int) { self.trigger = trigger }

    var body: some View {
        ZStack {
            if let start, !reduceMotion {
                TimelineView(.animation) { timeline in
                    Canvas { context, size in
                        let elapsed = timeline.date.timeIntervalSince(start)
                        guard elapsed >= 0, elapsed < Self.duration else { return }
                        draw(&context, center: CGPoint(x: size.width / 2, y: size.height / 2),
                             elapsed: CGFloat(elapsed))
                    }
                }
                .transition(.identity)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: trigger) { _, _ in
            guard !reduceMotion else { return }
            start = Date()
        }
        // Chaque fête a sa tâche ; une nouvelle fête annule la précédente.
        // À la fin (ou à la disparition), la TimelineView est retirée : plus
        // aucune image n'est calculée.
        .task(id: start) {
            guard let began = start else { return }
            try? await Task.sleep(for: .seconds(Self.duration))
            if start == began { start = nil }
        }
    }

    private func draw(_ context: inout GraphicsContext, center: CGPoint, elapsed t: CGFloat) {
        var rng = SeededGenerator(seed: UInt64(truncatingIfNeeded: trigger) &+ 1)
        let colors = [Brand.goal, Brand.goalLight, Brand.waterLight]
        let fade = 1 - t / CGFloat(Self.duration)
        for i in 0..<Self.count {
            let base = Double(i) / Double(Self.count) * 2 * .pi
            let angle = base + Double.random(in: -0.12...0.12, using: &rng)
            let speed = CGFloat.random(in: 280...420, using: &rng)
            let side = CGFloat.random(in: 4...8, using: &rng)
            let x = center.x + cos(angle) * speed * t
            let y = center.y + sin(angle) * speed * t + 0.5 * Self.gravity * t * t
            let rect = CGRect(x: x - side / 2, y: y - side / 2, width: side, height: side)
            context.fill(Path(ellipseIn: rect), with: .color(colors[i % 3].opacity(fade)))
        }
    }
}

/// Générateur déterministe (SplitMix64) : une même fête donne la même gerbe.
private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
