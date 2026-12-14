//
//  HydrationManager+Programs.swift
//  HydroBar
//
//  Programmes de rappels (spec Santé § 5). « Au réveil » et « Avant de
//  dormir » sont synchronisés (iPhone et Mac) ; « Après le sport » est
//  propre à l'iPhone. Changer un programme reprogramme les rappels.
//

import Foundation

extension HydrationManager {

    var reminderPrograms: ReminderPrograms { ReminderPrograms.load(from: .standard) }

    func setWakeProgram(_ isOn: Bool) {
        updatePrograms { $0.set(isOn, forKey: ReminderPrograms.wakeKey) }
    }

    func setBedtimeProgram(_ isOn: Bool) {
        updatePrograms { $0.set(isOn, forKey: ReminderPrograms.bedtimeKey) }
    }

    func setBedtimeLead(minutes: Int) {
        guard ReminderPrograms.leadChoices.contains(minutes) else { return }
        updatePrograms { $0.set(minutes, forKey: ReminderPrograms.bedtimeLeadKey) }
    }

    private func updatePrograms(_ write: (UserDefaults) -> Void) {
        objectWillChange.send()
        write(.standard)
        scheduleNotifications()
    }

    /// « Après le sport » : iPhone seulement, jamais synchronisé.
    var workoutProgramEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: DeviceOnlyKeys.programWorkout) }
        set {
            objectWillChange.send()
            UserDefaults.standard.set(newValue, forKey: DeviceOnlyKeys.programWorkout)
        }
    }

    /// Première prise réelle d'aujourd'hui : « Au réveil » est alors sauté.
    func firstIntakeToday(now: Date) -> Date? {
        log.events(on: now, calendar: .current).first { !$0.isAggregate }?.date
    }
}
