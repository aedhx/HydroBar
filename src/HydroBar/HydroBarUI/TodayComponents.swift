//
//  TodayComponents.swift
//  HydroBarUI
//
//  Éléments de l'écran Aujourd'hui, partagés entre le popover Mac et l'app
//  iPhone : fond des boutons de preset et pastille du type de journée.
//

import SwiftUI

#if os(macOS)
/// Fond des boutons de preset : Liquid Glass sur macOS 26, teinté d'eau et
/// réactif au survol ; le fond actuel sur les versions précédentes.
struct PresetSurface: ViewModifier {
    @Environment(\.isFelt) private var isFelt
    @State private var isHovered = false

    @ViewBuilder func body(content: Content) -> some View {
        if isFelt {
            content
                .background { FeltFill(.rounded(10), isHovered ? \.keyStrong : \.key) }
                .onHover { isHovered = $0 }
        } else {
            glass(content)
        }
    }

    @ViewBuilder private func glass(_ content: Content) -> some View {
        // glassEffect n'existe qu'à partir du SDK 26 (Xcode 26, Swift 6.2) : avec
        // un Xcode plus ancien, seul le fond classique est compilé.
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            content.glassEffect(.regular.tint(Theme.water.opacity(0.25)).interactive(),
                                in: .rect(cornerRadius: Theme.Radius.control))
        } else {
            classic(content)
        }
        #else
        classic(content)
        #endif
    }

    private func classic(_ content: Content) -> some View {
        content
            .background(Theme.presetFill)
            .cornerRadius(Theme.Radius.control)
    }
}
#endif

/// « Jour off · 10:00–22:00 » : le type de la journée et sa plage active, en
/// un coup d'œil. Un menu permet de changer pour aujourd'hui seulement.
struct DayKindChip: View {
    @ObservedObject var manager: HydrationManager

    var body: some View {
        let rules = manager.todayRules
        let isOff = rules.kind == .off
        Menu {
            Picker(String(localized: "Today", comment: "Popover: today's day type menu title"),
                   selection: Binding(get: { manager.todayKind }, set: { manager.setTodayKind($0) })) {
                Text("Work Day", comment: "Day type").tag(DayKind.work)
                Text("Day Off", comment: "Day type").tag(DayKind.off)
            }
            .pickerStyle(.inline)
            .disabled(manager.todayKindSetByFocus)
        } label: {
            Label {
                Text(verbatim: summary(rules))
            } icon: {
                Image(systemName: isOff ? "sun.max" : "briefcase")
            }
            .font(Theme.Font.caption)
            #if os(macOS)
            .foregroundStyle(Theme.label2)
            #else
            .foregroundColor(.secondary)
            #endif
        }
        #if os(macOS)
        .menuStyle(.borderlessButton)
        #endif
        .menuIndicator(.hidden)
        .fixedSize()
        #if os(macOS)
        .popoverFocusRing()
        #endif
        .accessibilityLabel(Text(verbatim: summary(rules)))
    }

    private func summary(_ rules: DayRules) -> String {
        let kind = rules.kind == .off
            ? String(localized: "Day Off", comment: "Day type")
            : String(localized: "Work Day", comment: "Day type")
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let start = ActiveWindow.wallClock(hour: rules.startHour, on: today, calendar: calendar),
              let end = ActiveWindow.wallClock(hour: rules.endHour, on: today, calendar: calendar)
        else { return kind }
        let style = Date.FormatStyle.dateTime.hour().minute()
        return "\(kind) · \(start.formatted(style))–\(end.formatted(style))"
    }
}
