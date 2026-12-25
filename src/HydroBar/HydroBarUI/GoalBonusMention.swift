//
//  GoalBonusMention.swift
//  HydroBar
//
//  Sous l'anneau, une mention discrète du bonus accepté du jour (spec
//  Santé § 4.3) : « dont +40 cl aujourd'hui », et « Retirer ». iPhone et
//  Mac : le Mac reçoit le bonus par la synchro sans savoir d'où il vient.
//

import SwiftUI

struct GoalBonusMention: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        let bonus = manager.todayGoalBonusMl
        if bonus > 0 {
            HStack(spacing: 8) {
                Text(verbatim: String(format: String(localized: "including %@ today",
                                                     comment: "Under the ring: today's accepted goal bonus; %@ is like +40 cl"),
                                      "+" + manager.displayValue(for: bonus)))
                Button(String(localized: "Remove", comment: "Button: remove data or today's goal bonus")) {
                    manager.removeTodayGoalBonus()
                }
                .buttonStyle(.borderless)
                #if os(macOS)
                .popoverFocusRing()
                #endif
                .disabled(manager.isLogReadOnly)
            }
            .modifier(GoalBonusMentionStyle())
        }
    }
}

private struct GoalBonusMentionStyle: ViewModifier {
    func body(content: Content) -> some View {
        #if os(iOS)
        content
            .font(BrandFonts.text(13, weight: .medium, relativeTo: .footnote))
            .foregroundStyle(Brand.labelOnDark2)
            .tint(Brand.waterLight)
        #else
        content
            .font(Theme.Font.caption)
            .foregroundStyle(Theme.note)
        #endif
    }
}
