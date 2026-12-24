//
//  DaysSettingsForm.swift
//  HydroBariOS
//
//  Jours off et congés. Même modèle que le Mac (DayPlan).
//

import SwiftUI

struct DaysSettingsForm: View {
    @ObservedObject var manager: HydrationManager

    @State private var leaveStart = Date()
    @State private var leaveEnd = Calendar.current.date(byAdding: .day, value: 6, to: Date()) ?? Date()
    @State private var editingLeave = false

    private var plan: DayPlan { manager.dayPlan }

    private func update(_ change: (inout DayPlan) -> Void) {
        var plan = manager.dayPlan
        change(&plan)
        manager.dayPlan = plan
    }

    var body: some View {
        SettingsForm {
            Section {
                Toggle(isOn: Binding(get: { plan.enabled }, set: { enabled in update { $0.enabled = enabled } })) {
                    Text("Different settings on days off", comment: "Toggle: enable day profiles")
                    // Allumé, les lignes qui suivent le disent d'elles-mêmes.
                    if !plan.enabled {
                        Text("Your usual settings describe a work day. Days off can start later, remind you less often and have their own goal.",
                             comment: "Explanation of days off")
                            .toggleNote()
                    }
                }
            }

            if plan.enabled {
                Section {
                    ForEach(orderedWeekdays, id: \.self) { weekday in
                        Toggle(isOn: Binding(
                            get: { plan.offWeekdays.contains(weekday) },
                            set: { off in
                                update { plan in
                                    if off { plan.offWeekdays.insert(weekday) } else { plan.offWeekdays.remove(weekday) }
                                }
                            }
                        )) {
                            Text(verbatim: Calendar.current.weekdaySymbols[weekday - 1].capitalized)
                        }
                    }
                } header: {
                    Text("My days off", comment: "Settings row: weekdays that are days off")
                }

                Section {
                    LabeledContent {
                        HourRangePicker(
                            start: Binding(
                                get: { plan.offStartHour },
                                set: { start in
                                    update { plan in
                                        plan.offStartHour = start
                                        // Jamais à cheval sur minuit, comme la plage habituelle.
                                        if plan.offEndHour <= start { plan.offEndHour = min(start + 1, 24) }
                                    }
                                }
                            ),
                            end: Binding(get: { plan.offEndHour }, set: { end in update { $0.offEndHour = end } })
                        )
                    } label: {
                        Text("Active hours", comment: "Days off: active hours label")
                    }

                    Toggle(isOn: Binding(get: { plan.offRemindersEnabled },
                                         set: { enabled in update { $0.offRemindersEnabled = enabled } })) {
                        Text("Reminders on days off", comment: "Toggle: reminders on days off")
                    }
                    if plan.offRemindersEnabled {
                        Picker(selection: Binding(get: { plan.offIntervalMinutes },
                                                  set: { minutes in update { $0.offIntervalMinutes = minutes } })) {
                            ForEach(DayPlan.selectableIntervals, id: \.self) { minutes in
                                Text(verbatim: intervalLabel(minutes)).tag(minutes)
                            }
                        } label: {
                            Text("Remind me", comment: "Reminder interval label")
                        }
                    }

                    AmountRow(manager: manager, title: Text("Own goal", comment: "Toggle: a different goal on days off"),
                              valueMl: plan.offGoalMl, rangeMl: HydrationLimits.goal,
                              placeholderMl: manager.defaultTargetMl,
                              onClear: { update { $0.offGoalMl = nil } }) { goal in
                        update { $0.offGoalMl = goal }
                    }
                } footer: {
                    Text("Without its own goal, a day off uses your goal for that day of the week.",
                         comment: "Explanation of the days off goal")
                }

                Section {
                    leaveRows
                } footer: {
                    Text("Every day of your time off follows your day-off settings.",
                         comment: "Explanation of the leave period")
                }
            }
        }
        .modifier(KeyboardDoneToolbar())
        .navigationTitle(Text("Days", comment: "Settings section: days off and time off"))
    }

    // MARK: Congés

    @ViewBuilder
    private var leaveRows: some View {
        if let end = plan.leaveEndDate(after: Date(), calendar: .current), !editingLeave {
            LabeledContent {
                Button(String(localized: "End", comment: "Button: end the leave period")) {
                    update { $0.clearLeave() }
                }
            } label: {
                Label(String(format: String(localized: "Days off until %@",
                                            comment: "Leave period status; %@ is a date"),
                             end.formatted(.dateTime.weekday(.wide).day().month(.wide))),
                      systemImage: "beach.umbrella")
            }
        } else if editingLeave {
            DatePicker(selection: $leaveStart, displayedComponents: .date) {
                Text("From", comment: "Leave period start")
            }
            DatePicker(selection: $leaveEnd, in: leaveStart..., displayedComponents: .date) {
                Text("To", comment: "Leave period end")
            }
            Button(String(localized: "Save", comment: "Save the leave period")) {
                update { $0.setLeave(from: leaveStart, to: leaveEnd, calendar: .current) }
                editingLeave = false
            }
            Button(String(localized: "Cancel", comment: "Cancel button"), role: .cancel) {
                editingLeave = false
            }
        } else {
            Button {
                leaveStart = Date()
                leaveEnd = Calendar.current.date(byAdding: .day, value: 6, to: Date()) ?? Date()
                editingLeave = true
            } label: {
                Text("Add Time Off…", comment: "Button: add a leave period")
            }
        }
    }

    // MARK: Formats

    /// Jours dans l'ordre de la locale (lundi d'abord en France).
    private var orderedWeekdays: [Int] {
        let first = Calendar.current.firstWeekday
        return (0..<7).map { (first - 1 + $0) % 7 + 1 }
    }

    private func intervalLabel(_ minutes: Int) -> String {
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .short
        formatter.allowedUnits = [.hour, .minute]
        let duration = formatter.string(from: TimeInterval(minutes * 60)) ?? "\(minutes) min"
        return String(format: String(localized: "Every %@", comment: "Reminder interval; %@ is a duration"), duration)
    }
}

#Preview {
    NavigationStack { DaysSettingsForm(manager: .shared) }
}
