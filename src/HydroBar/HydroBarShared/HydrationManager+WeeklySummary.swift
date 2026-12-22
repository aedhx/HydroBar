//
//  HydrationManager+WeeklySummary.swift
//  HydroBar
//
//  Bilan de la semaine : envoyé par le minuteur sur Mac, programmé à l'avance
//  sur iPhone, où l'app dort à l'heure voulue.
//

import Foundation
import UserNotifications

extension HydrationManager {
    static let weeklySummaryID = "WEEKLY_SUMMARY"
    /// Date du bilan programmé, propre à l'appareil : jamais synchronisée.
    private static let plannedSummaryKey = "weeklySummaryPlannedAt"

    private var plannedSummaryDate: Date? {
        UserDefaults.standard.object(forKey: Self.plannedSummaryKey) as? Date
    }

    /// Retire le bilan en attente (rien sur Mac). Retiré avant son heure, il
    /// n'est pas parti : sa date est oubliée.
    func cancelWeeklySummary() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.weeklySummaryID])
        if let date = plannedSummaryDate, date > Date() {
            UserDefaults.standard.removeObject(forKey: Self.plannedSummaryKey)
        }
    }

    private func weeklySummaryContent(asOf today: HydrationStats.Today, includesStreak: Bool) -> UNMutableNotificationContent {
        let summary = HydrationStats.weekSummary(history: historyEntries, today: today)
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Your week", comment: "Weekly summary notification title")
        var body = String(localized: "Goal reached \(summary.goalDays) days out of 7, \(displayValue(for: summary.averageMl)) a day on average.",
                          comment: "Weekly summary; first number is a day count, then an amount")
        if includesStreak, showStreak, currentStreak > 1 {
            body += " " + String(localized: "Current streak: \(currentStreak) days.",
                                 comment: "Weekly summary streak; the number is the streak length")
        }
        content.body = body
        content.sound = .default
        return content
    }

    #if os(macOS)
    /// Appelée par le minuteur : le dernier jour de la semaine, une heure avant
    /// la fin de la plage active, une notification résume la semaine.
    func sendWeeklySummaryIfDue() {
        guard isJournalAvailable, remindersActive, weeklySummaryEnabled, !isQuietMode else { return }
        let now = Date()
        let hour = max(todayRules.endHour - 1, todayRules.startHour)
        guard let key = HydrationStats.weeklySummaryKeyIfDue(now: now, hour: hour,
                                                            lastSentKey: lastWeeklySummaryWeek)
        else { return }
        lastWeeklySummaryWeek = key

        let content = weeklySummaryContent(asOf: todayForStats, includesStreak: true)
        let request = UNNotificationRequest(identifier: Self.weeklySummaryID, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
    #else
    /// iPhone : programmé, et refait à chaque reprogrammation des rappels (donc
    /// à chaque prise) avec les chiffres du moment. Appelée seulement quand
    /// les rappels peuvent partir.
    func scheduleWeeklySummary(now: Date) {
        guard weeklySummaryEnabled else { return }
        let calendar = Calendar.current
        let next = HydrationStats.unsentWeeklySummary(now: now, calendar: calendar, lastPlanned: plannedSummaryDate,
                                                      lastSentKey: lastWeeklySummaryWeek) { day in
            let rules = self.dayRules(on: day)
            return max(rules.endHour - 1, rules.startHour)
        }
        guard let date = next,
              let day = HydrationStats.summaryDay(on: date, today: todayForStats,
                                                  targetMl: clampedGoal(plannedGoal(on: date)),
                                                  history: historyEntries, calendar: calendar)
        else { return }
        // La série d'aujourd'hui ne vaut plus pour un autre jour.
        let content = weeklySummaryContent(asOf: day, includesStreak: calendar.isDate(date, inSameDayAs: now))
        let trigger = ReminderTrigger.confirmed(ReminderTrigger.make(at: date, now: now, calendar: calendar),
                                                at: date, now: now)
        UserDefaults.standard.set(date, forKey: Self.plannedSummaryKey)
        let request = UNNotificationRequest(identifier: Self.weeklySummaryID, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request) { error in
            if let error {
                Self.logger.error("Échec de programmation du bilan: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
    #endif
}
