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

    /// Le symbole seul dit l'état : VoiceOver l'énonce.
    private var state: Text {
        if streak.paused { return Text("Paused", comment: "Widget streak state, VoiceOver") }
        return streak.todayRegular
            ? Text("Today counts", comment: "Widget streak state, VoiceOver: today already reached half of the goal")
            : Text("Today in progress", comment: "Widget streak state, VoiceOver: today has not reached half of the goal yet")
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
        .accessibilityValue(state)
    }
}
