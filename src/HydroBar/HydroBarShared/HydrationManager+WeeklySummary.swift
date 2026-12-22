//
//  HydrationManager+WeeklySummary.swift
//  HydroBar
//
//  Bilan de la semaine : envoyé par le minuteur sur Mac, programmé à l'avance
//  sur iPhone, où l'app dort à l'heure voulue. Ce qu'il dit et quand il se
//  tait : Core/WeeklySummary.swift.
//

import Foundation
import UserNotifications

extension HydrationManager {
    static let weeklySummaryID = "WEEKLY_SUMMARY"
    /// Le bilan programmé, propre à l'appareil : jamais synchronisé.
    private static let plannedSummaryKey = "weeklySummaryPlanned"

    private var plannedSummary: WeeklySummary.Mark? {
        UserDefaults.standard.data(forKey: Self.plannedSummaryKey)
            .flatMap { try? JSONDecoder().decode(WeeklySummary.Mark.self, from: $0) }
    }

    /// Retire le bilan en attente (rien sur Mac). Retiré avant son heure, il
    /// n'est pas parti : sa trace est oubliée.
    func cancelWeeklySummary() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.weeklySummaryID])
        if let date = plannedSummary?.date(calendar: .current), date > Date() {
            UserDefaults.standard.removeObject(forKey: Self.plannedSummaryKey)
        }
    }

    /// Sans son : il peut tomber à la même minute que le dernier appel.
    static func weeklySummaryNotification(_ body: WeeklySummary.Body, streak: Int, dueAt: Date,
                                          format: (Double) -> String) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Your week", comment: "Weekly summary notification title")
        switch body {
        case .neutral:
            content.body = String(localized: "Your week is ready to look at.",
                                  comment: "Weekly summary scheduled ahead of time, without figures")
        case .figures(let goalDays, let averageMl):
            var text: String
            if let goalDays {
                text = String(localized: "Goal reached \(goalDays) days out of 7, \(format(averageMl)) a day on average.",
                              comment: "Weekly summary; first number is a day count, then an amount")
            } else {
                text = String(localized: "\(format(averageMl)) a day on average.",
                              comment: "Weekly summary when the goal was never reached; the value is an amount")
            }
            if streak > 1 {
                text += " " + String(localized: "Current streak: \(streak) days.",
                                     comment: "Weekly summary streak; the number is the streak length")
            }
            content.body = text
        }
        content.userInfo = [NotificationID.dueAtInfo: dueAt.timeIntervalSince1970]
        return content
    }

    private func weeklySummaryQuiet(on date: Date) -> WeeklySummary.Quiet {
        WeeklySummary.Quiet(snoozedUntil: remindersSnoozedUntil,
                            remindersEnabled: dayRules(on: date).remindersEnabled,
                            pauses: streakPauses, leave: declaredLeave)
    }

    private func weeklySummaryRequest(_ body: WeeklySummary.Body, dueAt date: Date,
                                      trigger: UNNotificationTrigger?) -> UNNotificationRequest {
        let content = Self.weeklySummaryNotification(body, streak: showStreak ? currentStreak : 0, dueAt: date,
                                                     format: displayValue(for:))
        return UNNotificationRequest(identifier: Self.weeklySummaryID, content: content, trigger: trigger)
    }

    #if os(macOS)
    /// Appelée par le minuteur : le dernier jour de la semaine, une heure avant
    /// la fin de la plage active, une notification résume la semaine.
    func sendWeeklySummaryIfDue() {
        guard isJournalAvailable, remindersActive, weeklySummaryEnabled, !isQuietMode else { return }
        let now = Date()
        let hour = max(todayRules.endHour - 1, todayRules.startHour)
        guard let key = HydrationStats.weeklySummaryKeyIfDue(now: now, hour: hour,
                                                            lastSentKey: lastWeeklySummaryWeek),
              let body = WeeklySummary.sentBody(today: todayForStats, history: historyEntries,
                                                quiet: weeklySummaryQuiet(on: now))
        else { return }
        lastWeeklySummaryWeek = key
        UNUserNotificationCenter.current().add(weeklySummaryRequest(body, dueAt: now, trigger: nil))
    }
    #else
    /// iPhone : programmé, et refait à chaque reprogrammation des rappels (donc
    /// à chaque prise). Sans chiffres : une prise notée depuis le widget ne le
    /// refait pas.
    /// Appelée seulement quand les rappels peuvent partir.
    func scheduleWeeklySummary(now: Date) {
        guard weeklySummaryEnabled else { return }
        let calendar = Calendar.current
        let next = HydrationStats.unsentWeeklySummary(now: now, calendar: calendar, lastPlanned: plannedSummary,
                                                      lastSentKey: lastWeeklySummaryWeek) { day in
            let rules = self.dayRules(on: day)
            return max(rules.endHour - 1, rules.startHour)
        }
        guard let date = next,
              let body = WeeklySummary.scheduledBody(on: date, today: todayForStats, history: historyEntries,
                                                     quiet: weeklySummaryQuiet(on: date))
        else { return }
        let trigger = ReminderTrigger.confirmed(ReminderTrigger.make(at: date, now: now, calendar: calendar),
                                                at: date, now: now)
        let mark = WeeklySummary.Mark(date: date, calendar: calendar)
        UserDefaults.standard.set(try? JSONEncoder().encode(mark), forKey: Self.plannedSummaryKey)
        UNUserNotificationCenter.current().add(weeklySummaryRequest(body, dueAt: date, trigger: trigger)) { error in
            if let error {
                Self.logger.error("Échec de programmation du bilan: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
    #endif
}
