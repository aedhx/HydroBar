//
//  ChallengeDots.swift
//  HydroBar
//
//  Les 7 jours d'un défi (spec Santé § 6.3). Les états se distinguent par le
//  remplissage et le contour, jamais par du rouge : validé plein, aujourd'hui
//  cerclé, à venir en contour fin, jour non compté gris pâle.
//

import SwiftUI

struct ChallengeDots: View {
    let days: [ChallengeDayState]
    var size: CGFloat = 12
    #if os(macOS)
    private let tones = ThemedTones()
    #endif

    var body: some View {
        HStack(spacing: size * 0.6) {
            ForEach(Array(days.enumerated()), id: \.offset) { _, state in
                dot(state).frame(width: size, height: size)
            }
        }
        // La carte porte la phrase VoiceOver complète.
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func dot(_ state: ChallengeDayState) -> some View {
        switch state {
        case .done: Circle().fill(accent)
        case .open: Circle().strokeBorder(accent, lineWidth: 2)
        case .future: Circle().strokeBorder(muted, lineWidth: 1)
        case .missed: Circle().fill(muted.opacity(0.35))
        }
    }

    private var accent: Color {
        #if os(iOS)
        Brand.waterLight
        #else
        tones(Theme.water, \.accent)
        #endif
    }

    private var muted: Color {
        #if os(iOS)
        Brand.labelOnDark2
        #else
        tones(.secondary, \.ink2)
        #endif
    }
}
