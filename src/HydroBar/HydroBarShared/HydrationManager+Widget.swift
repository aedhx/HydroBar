//
//  HydrationManager+Widget.swift
//  HydroBar
//
//  L'instantané partagé avec le widget (App Group) : total, objectif, sept
//  derniers jours, touches et boissons, série calme et thème de l'anneau.
//  Aussi : les prises notées par le widget, et l'écriture différée de
//  l'instantané.
//

import Combine
import Foundation
import WidgetKit

extension HydrationManager {
    /// Journal illisible pour l'instant : l'instantané précédent reste, plutôt
    /// qu'un total à zéro.
    func writeWidgetSnapshot() {
        guard isJournalAvailable else { return }
        let previous = AppGroupStore.read()
        let snapshot = shownSnapshot(now: Date())
        let waiting = isLogReadOnly ? [] : AppGroupStore.pendingDrinks.waiting
        AppGroupStore.write(snapshot.counting(waiting, now: snapshot.lastUpdated))
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetKeys.widgetKind)
        // La touche du Centre de contrôle affiche la première touche de l'app.
        #if compiler(>=6.2)
        if #available(macOS 26.0, iOS 18.0, *),
           previous.widgetPresets.first != snapshot.widgetPresets.first || previous.unit != snapshot.unit {
            ControlCenter.shared.reloadControls(ofKind: WidgetKeys.controlKind)
        }
        #endif
        NotificationCenter.default.post(name: .hydrationSnapshotWritten, object: nil)
    }

    /// Ce que l'app affiche, appui long en cours compris, sans les prises qui
    /// attendent dans la file.
    func shownSnapshot(now: Date) -> HydrationSnapshot {
        let presets = quickPresets
        return HydrationSnapshot(
            currentMl: currentMl,
            targetMl: targetMl,
            unit: selectedUnit.rawValue,
            lastUpdated: now,
            weekHistory: getLast7DaysSnapshotsForWidget(),
            presetsMl: presets.map(\.ml),
            presets: presets.map(snapshotPreset),
            drinks: snapshotDrinks,
            streak: streakSnapshot,
            ringTheme: SupportPack.snapshotRingTheme(known: supportStateKnown,
                                                     effective: effectiveRingTheme,
                                                     previous: AppGroupStore.read().ringTheme),
            nextTargetMl: Calendar.current.date(byAdding: .day, value: 1, to: now).map { clampedGoal(plannedGoal(on: $0)) }
        )
    }

    /// Builds the last 7 days of HistoryEntrySnapshot values for the widget.
    /// Uses historyEntries (30-day canonical source). Synthesizes today's entry from
    /// currentMl + targetMl since today's write may not yet be flushed to historyEntries.
    private func getLast7DaysSnapshotsForWidget() -> [HistoryEntrySnapshot] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        var snapshots: [HistoryEntrySnapshot] = []

        for dayOffset in (0..<7).reversed() {
            guard let date = calendar.date(byAdding: .day, value: -dayOffset, to: today) else { continue }

            if calendar.isDate(date, inSameDayAs: today) {
                // Today: use live currentMl (not yet in historyEntries)
                snapshots.append(HistoryEntrySnapshot(
                    date: date,
                    amountMl: currentMl,
                    targetMl: targetMl
                ))
            } else if let entry = historyEntries.first(where: { calendar.isDate($0.date, inSameDayAs: date) }) {
                snapshots.append(HistoryEntrySnapshot(
                    date: entry.date,
                    amountMl: entry.amountMl,
                    targetMl: entry.targetMl
                ))
            }
            // Days with no recorded data are omitted (widget handles empty weekHistory gracefully)
        }

        return snapshots
    }

    // MARK: - Widget → App Sync

    /// Écoute la notification Darwin que le widget poste après un ajout (cf.
    /// `AppGroupStore.widgetDidAddWaterNotification`). Le rappel C ne peut rien
    /// capturer : il passe par le singleton, qui vit autant que l'app.
    func setupAppGroupObserver() {
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            nil,
            { _, _, _, _, _ in
                DispatchQueue.main.async {
                    HydrationManager.shared.applyPendingWidgetDrinks()
                }
            },
            AppGroupStore.widgetDidAddWaterNotification as CFString,
            nil,
            .deliverImmediately
        )
    }

    /// Applique les prises notées par `AddWaterIntent` (widget, Centre de contrôle).
    /// - Returns: comme `applyPendingDrinks()`.
    @discardableResult
    func applyPendingWidgetDrinks() -> Bool {
        guard applyPendingDrinks() else { return false }
        #if os(iOS)
        // Widget ou Centre de contrôle : les astuces correspondantes n'ont plus lieu d'être.
        TipLedger.noteQuickAdd()
        #endif
        return true
    }

    /// Applique les prises de la file, du widget ou de la montre, chacune à
    /// l'heure de son tap : sur iPhone, l'app ne lit celles du widget qu'au
    /// retour au premier plan ou au rafraîchissement de fond suivant.
    /// Une prise du jour compte comme un ajout (pastille, rappels affichés,
    /// célébration) ; une prise d'un jour passé, comme une prise oubliée, sans
    /// notification d'objectif pour ce jour-là. Une boisson perso qu'iCloud
    /// n'a pas encore rendue attend dans la file, relue chaque minute.
    /// - Returns: `true` si au moins une prise a été appliquée ; les rappels
    ///   sont alors déjà reprogrammés.
    func applyPendingDrinks() -> Bool {
        let recovering = JournalRecovery.mayReturnDrinks(in: .standard, syncAllowed: AppSync.gate.allowsSync)
        let drinks = journal.consumePendingDrinks(from: AppGroupStore.pendingDrinks, recovering: recovering)
        guard !drinks.isEmpty else { return false }
        // Une prise d'hier lue ce matin : la journée bascule d'abord.
        rollOverIfNewDay()
        let previousTotal = journal.todayTotal
        let now = Date()
        let previousLastDrink = getLastWaterAddedDate()
        var latestTap: Date?
        var addedTodayMl = 0.0
        for event in journal.applyPending(drinks, goalOn: { clampedGoal(plannedGoal(on: $0)) }) {
            if journal.calendar.isDate(event.date, inSameDayAs: now) { addedTodayMl += event.hydratedMl }
            latestTap = max(latestTap ?? event.date, event.date)
        }
        guard let latestTap else { return false }
        publishJournal()
        // Les rappels partent de la dernière prise : l'heure du tap, pas celle de la lecture.
        if previousLastDrink.map({ latestTap > $0 }) ?? true {
            lastWaterAddedDateString = DateFormat.iso8601.string(from: latestTap)
        }
        if addedTodayMl > 0 {
            showReminderBadge = false
            clearDeliveredReminders()
        }
        scheduleNotifications()
        celebrateIfGoalJustReached(previousTotal: previousTotal)
        syncToAppGroup()
        if addedTodayMl > 0 { intakeAdded.send(addedTodayMl) }
        return true
    }

    // MARK: - Persistance différée

    private static let persistDelay: TimeInterval = 0.5

    /// Conservé sous ce nom : c'est l'appel des points de mutation (objectif,
    /// unité, bascule de jour, ajout, annulation, reset).
    func syncToAppGroup() {
        schedulePersist()
    }

    private func schedulePersist() {
        pendingPersist?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.flushPendingWrites() }
        pendingPersist = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.persistDelay, execute: work)
    }

    /// Écrit immédiatement tout ce qui attend. Appelé à la fin d'un appui long et
    /// à la fermeture de l'app : un délai ne doit jamais coûter une donnée.
    func flushPendingWrites() {
        pendingPersist?.cancel()
        pendingPersist = nil
        writeWidgetSnapshot()
    }
}
