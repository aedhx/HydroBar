//
//  HourRangePicker.swift
//  HydroBarUI
//
//  Plage horaire des journées, partagée entre les réglages Mac et iPhone.
//

import SwiftUI

/// Plage horaire : deux menus, l'heure de fin toujours après celle de début.
struct HourRangePicker: View {
    @Binding var start: Int
    @Binding var end: Int

    var body: some View {
        HStack(spacing: 8) {
            Picker(selection: $start) {
                ForEach(HydrationPace.selectableStartHours, id: \.self) { hour in
                    Text(verbatim: Self.label(for: hour)).tag(hour)
                }
            } label: {
                EmptyView()
            }
            Text("to", comment: "Separator between start and end hour")
                .foregroundStyle(.secondary)
            Picker(selection: $end) {
                ForEach(HydrationPace.selectableEndHours.filter { $0 > start }, id: \.self) { hour in
                    Text(verbatim: Self.label(for: hour)).tag(hour)
                }
            } label: {
                EmptyView()
            }
        }
        .labelsHidden()
        .fixedSize()
    }

    /// Heure formatée selon la locale (« 8 AM » ou « 08:00 » selon la région).
    static func label(for hour: Int) -> String {
        // 24 = minuit de fin de journée, affiché comme 0 h.
        let normalized = hour == 24 ? 0 : hour
        guard let date = Calendar.current.date(bySettingHour: normalized, minute: 0, second: 0, of: Date()) else {
            return String(format: "%02d:00", normalized)
        }
        return date.formatted(.dateTime.hour().minute())
    }
}
