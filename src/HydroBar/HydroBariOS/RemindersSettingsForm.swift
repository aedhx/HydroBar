//
//  RemindersSettingsForm.swift
//  HydroBariOS
//
//  Rappels : activation, intervalle, heures actives, rappels adaptés à
//  l'allure, dernier rappel, bilan hebdomadaire, silence, pause.
//

import SwiftUI

struct RemindersSettingsForm: View {
    @ObservedObject var manager: HydrationManager
    /// Le système a refusé les notifications à l'activation des rappels.
    @State private var notificationsDenied = false

    private var intervalLabel: Text {
        Text("Remind me", comment: "Reminder interval label")
    }

    var body: some View {
        SettingsForm {
            Section {
                Toggle(isOn: Binding(
                    get: { manager.remindersAllowed },
                    set: { newValue in
                        // Le didSet de notificationsEnabled programme ou annule les rappels.
                        manager.setRemindersEnabled(newValue) { granted in
                            notificationsDenied = newValue && !granted
                        }
                    }
                )) {
                    Text("Enable reminders", comment: "Toggle label to enable reminders")
                }
                ReminderDeviceToggle(manager: manager, sync: AppSync.coordinator)
                // Refus visible et rattrapable, au lieu d'un interrupteur qui
                // revient en arrière sans explication. Aussi quand les rappels,
                // allumés sur l'autre appareil, sont refusés par le système ici.
                if notificationsDenied || (manager.notificationsEnabled && manager.notificationPermission == .denied) {
                    Button {
                        manager.openNotificationSettings()
                    } label: {
                        Text("Notifications are turned off for HydroBar in Settings.",
                             comment: """
                             iPhone: shown when the user enables reminders but notifications are denied \
                             (the iOS Settings app, not macOS System Settings)
                             """)
                            .foregroundStyle(SettingsWarningStyle())
                    }
                }
            }

            if manager.remindersActive {
                Section {
                    Picker(selection: Binding(
                        get: { manager.notificationInterval },
                        set: { newValue in
                            manager.notificationInterval = newValue
                            manager.scheduleNotifications()
                        }
                    )) {
                        ForEach(NotificationInterval.allCases, id: \.self) { interval in
                            Text(verbatim: interval.localizedString).tag(interval)
                        }
                    } label: {
                        intervalLabel
                    }
                    if manager.notificationInterval == .custom {
                        LabeledContent {
                            ValidatedNumberField(
                                value: Double(manager.reminderIntervalMinutes),
                                range: Double(HydrationLimits.reminderMinutes.lowerBound)...Double(HydrationLimits.reminderMinutes.upperBound),
                                format: { NumberInput.fieldText($0, fractionDigits: 0...0) },
                                alignment: .trailing,
                                fieldWidth: 90,
                                suffix: String(localized: "minutes", comment: "Unit label for custom notification minutes"),
                                onCommit: { minutes in
                                    manager.customNotificationMinutes = Int(minutes.rounded())
                                    manager.scheduleNotifications()
                                }
                            )
                        } label: {
                            intervalLabel
                        }
                    }
                }
            }

            Section {
                LabeledContent {
                    HourRangePicker(
                        start: Binding(
                            get: { manager.activeHoursStart },
                            set: { newValue in
                                manager.activeHoursStart = newValue
                                // La plage ne doit jamais passer minuit : la journée est
                                // remise à zéro à 0 h, une plage à cheval porterait sur
                                // deux journées de données différentes.
                                if manager.activeHoursEnd <= newValue {
                                    manager.activeHoursEnd = min(newValue + 1, 24)
                                }
                            }
                        ),
                        end: Binding(get: { manager.activeHoursEnd }, set: { manager.activeHoursEnd = $0 })
                    )
                } label: {
                    Text("Active hours", comment: "Settings row: active hours")
                }
            } footer: {
                if !manager.remindersActive {
                    Text("Used by the pace marker on the ring: it shows where you should be at this time of day.",
                         comment: "Explanation for the active hours setting")
                }
            }

            if manager.remindersActive {
                Section {
                    Toggle(isOn: Binding(get: { manager.adaptiveReminders }, set: { manager.adaptiveReminders = $0 })) {
                        Text("Adapt to my pace", comment: "Toggle: reminders adapt to pace and to missed reminders")
                        Text("Reminders stop once your goal is reached, come a bit sooner when you're behind, and space out when you don't respond.",
                             comment: "Explanation of how reminders are scheduled")
                            .toggleNote()
                    }
                    Toggle(isOn: Binding(get: { manager.lastCallEnabled }, set: { manager.lastCallEnabled = $0 })) {
                        Text("Last call", comment: "Toggle: last call notification")
                        Text("One hour before your day ends, if your goal isn't reached yet.",
                             comment: "Explanation of the last call notification")
                            .toggleNote()
                    }
                    Toggle(isOn: Binding(get: { manager.weeklySummaryEnabled }, set: { manager.weeklySummaryEnabled = $0 })) {
                        Text("Weekly summary", comment: "Toggle: weekly summary notification")
                    }
                }

                Section {
                    snoozeRow
                    // Le changement reprogramme les rappels (didSet).
                    Toggle(isOn: Binding(get: { manager.doNotDisturb }, set: { manager.doNotDisturb = $0 })) {
                        Text("Do Not Disturb Mode", comment: "Toggle label for Do Not Disturb mode")
                    }
                    if manager.focusFilterQuiet {
                        Text("A Focus filter is silencing reminders.", comment: "Shown while the HydroBar Focus filter is active on iPhone")
                            .settingsNote()
                    }
                }
            }
        }
        .modifier(KeyboardDoneToolbar())
        .navigationTitle(Text("Reminders", comment: "Settings tab"))
    }

    /// L'état de la pause est toujours visible et annulable.
    @ViewBuilder
    private var snoozeRow: some View {
        if let until = manager.remindersSnoozedUntil {
            LabeledContent {
                Button(String(localized: "Resume", comment: "Button to end the reminders pause")) {
                    manager.resumeReminders()
                }
            } label: {
                Text(String(format: String(localized: "Paused until %@",
                                           comment: "Reminders snooze status; %@ is a time"),
                            until.formatted(date: .omitted, time: .shortened)))
            }
        } else {
            LabeledContent {
                Menu {
                    ForEach(SnoozeOption.allCases) { option in
                        Button(option.title) { manager.snoozeReminders(option) }
                    }
                } label: {
                    Text("Pause…", comment: "Snooze menu button")
                }
            } label: {
                Text("Pause reminders", comment: "Label of the snooze menu in settings")
            }
        }
    }
}

#Preview {
    NavigationStack { RemindersSettingsForm(manager: .shared) }
}
