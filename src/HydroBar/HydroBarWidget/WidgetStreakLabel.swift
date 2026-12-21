//
//  WidgetStreakLabel.swift
//  HydroBarWidget
//
//  La série dans les widgets iPhone : une goutte et un chiffre. L'état « en
//  cours » reste neutre et ne s'intensifie pas à l'approche de minuit.
//  Compilé par les deux widgets, mais affiché seulement sur iOS.
//

import SwiftUI

struct WidgetStreakLabel: View {
    let streak: StreakSnapshot

    private var symbol: String {
        if streak.paused { return "pause.circle" }
        return streak.todayRegular ? "drop.fill" : "drop"
    }

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: symbol)
            Text(streak.current, format: .number)
                .monospacedDigit()
        }
        .font(.caption2.weight(.semibold))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(streak.current) regular days",
                                 comment: "Streak length; a regular day reaches half of the goal"))
    }
}
