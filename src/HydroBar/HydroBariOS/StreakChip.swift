//
//  StreakChip.swift
//  HydroBariOS
//
//  La puce de série sous la légende d'Aujourd'hui (spec § 7.1). Bleu d'eau,
//  jamais de rouge ni de « série perdue ». Le passage à 50 % est un palier
//  discret : la goutte se remplit, le chiffre roule, un tic haptique léger.
//

import SwiftUI

struct StreakChip: View {
    let status: StreakStatus
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isRegular: Bool { status.today == .regular }

    private var symbol: String {
        switch status.today {
        case .regular: return "drop.fill"
        case .inProgress: return "drop"
        case .paused: return "pause.circle"
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isRegular ? Brand.waterLight : Brand.labelOnDark2)
                    .contentTransition(.symbolEffect(.replace))
                Text(verbatim: StreakText.summary(status))
                    .font(BrandFonts.text(14, weight: .medium, relativeTo: .subheadline))
                    .monospacedDigit()
                    .foregroundStyle(Brand.labelOnDark)
                    .contentTransition(.numericText(value: Double(status.current)))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background { PieceFill(Capsule(), Brand.chip, felt: FeltFill(.capsule, \.plate)) }
            .overlay { GlassRim(Capsule(), Brand.keyRim) }
            // Zone tactile de 44 pt sans grossir la capsule.
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .animation(reduceMotion ? nil : Brand.uiCurve(0.4), value: status.current)
        // Coupé avec « Vibrations » (spec Sensations § 9).
        .gatedSensoryFeedback(.impact(weight: .light), trigger: isRegular, condition: { old, new in !old && new })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: StreakText.accessibility(status)))
        .accessibilityHint(Text("Shows your streak details", comment: "VoiceOver hint of the streak chip"))
        .accessibilityAddTraits(.isButton)
    }
}
