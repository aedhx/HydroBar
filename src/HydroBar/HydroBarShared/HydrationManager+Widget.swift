//
//  HydrationManager+Widget.swift
//  HydroBar
//
//  L'instantané partagé avec le widget (App Group) : total, objectif, sept
//  derniers jours, touches et boissons, série calme et thème de l'anneau.
//  À part pour garder HydrationManager.swift sous la limite de longueur du lint.
//

import Foundation
import WidgetKit

extension HydrationManager {
    /// Journal illisible pour l'instant : l'instantané précédent reste, plutôt
    /// qu'un total à zéro.
    func writeWidgetSnapshot() {
        guard isJournalAvailable else { return }
        let presets = quickPresets
        let previous = AppGroupStore.read()
        let snapshot = HydrationSnapshot(
            currentMl: currentMl,
            targetMl: targetMl,
            unit: selectedUnit.rawValue,
            lastUpdated: Date(),
            weekHistory: getLast7DaysSnapshotsForWidget(),
            presetsMl: presets.map(\.ml),
            presets: presets.map(snapshotPreset),
            drinks: snapshotDrinks,
            streak: streakSnapshot,
            ringTheme: SupportPack.snapshotRingTheme(known: supportStateKnown,
                                                     effective: effectiveRingTheme,
                                                     previous: previous.ringTheme)
        )
        AppGroupStore.write(snapshot)
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetKeys.widgetKind)
        // La touche du Centre de contrôle affiche la première touche de l'app.
        #if compiler(>=6.2)
        if #available(macOS 26.0, iOS 18.0, *),
           previous.widgetPresets.first != snapshot.widgetPresets.first || previous.unit != snapshot.unit {
            ControlCenter.shared.reloadControls(ofKind: WidgetKeys.controlKind)
        }
        #endif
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
}
