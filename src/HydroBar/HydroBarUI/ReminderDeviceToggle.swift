//
//  ReminderDeviceToggle.swift
//  HydroBar
//
//  « Sur cet iPhone », « Sur ce Mac » : coupe les rappels de cet appareil sans
//  toucher aux autres. Sous l'interrupteur principal des rappels, qui, lui, est
//  synchronisé (Mac et iPhone).
//

import SwiftUI

/// Sous les programmes : pourquoi ils ne sonneront pas ici.
enum ProgramsNote {
    static func text(allowed: Bool, onThisDevice: Bool) -> String? {
        guard allowed else {
            return String(localized: "Programs are reminders: turn on reminders to receive them.",
                          comment: "Programs footer when reminders are off")
        }
        guard !onThisDevice else { return nil }
        return String(localized: "Reminders are turned off on this device: turn them back on in Reminders.",
                      comment: "Programs footer when reminders are silenced on this device only; Reminders is the settings page")
    }
}

struct ReminderDeviceToggle: View {
    @ObservedObject var manager: HydrationManager
    @ObservedObject var sync: SyncCoordinator

    var body: some View {
        if manager.showsDeviceSwitch(syncEnabled: sync.gate.allowsSync && sync.isEnabled) {
            Toggle(isOn: Binding(get: { manager.remindersOnThisDevice },
                                 set: { manager.setRemindersOnThisDevice($0) })) {
                Text(verbatim: Self.title)
                Text("Turns off reminders and the weekly summary here only. Your other devices keep theirs.",
                     comment: "Explanation of the toggle that silences reminders on this device only")
                    .toggleNote()
            }
        }
    }

    private static var title: String {
        #if os(macOS)
        String(localized: "On this Mac", comment: "Toggle: reminders ring on this Mac")
        #else
        // L'app iPhone tourne aussi sur iPad, où l'idiome reste `.phone` : seul
        // le modèle dit la vérité.
        UIDevice.current.userInterfaceIdiom == .phone && UIDevice.current.model.hasPrefix("iPhone")
            ? String(localized: "On this iPhone", comment: "Toggle: reminders ring on this iPhone")
            : String(localized: "On this device", comment: "Toggle: reminders ring on this device (iPad)")
        #endif
    }
}
