//
//  WatchStore.swift
//  HydroBarWatch
//
//  Ce que les écrans lisent, et les deux gestes. Chaque changement est
//  enregistré, puis montré par la complication, puis envoyé à l'iPhone : l'app
//  peut s'endormir n'importe où, la file repart au réveil suivant.
//

import Foundation
import os
import WidgetKit

@MainActor
final class WatchStore: ObservableObject {
    static let shared = WatchStore()

    private static let logger = Logger(subsystem: "com.adxcool.HydroBar", category: "watch")

    @Published private(set) var ledger = WatchLedger()

    private let file = WatchLedgerFile(directory: WatchStore.directory)
    /// Le fichier ne se lit pas avant le premier déverrouillage de la montre :
    /// d'ici là, rien ne change ni ne s'écrit.
    private var isLoaded = false
    private var isSaved = true

    private var calendar: Calendar { .current }

    /// L'App Group de la montre, partagé avec sa complication. Celui de
    /// l'iPhone porte le même nom, mais c'est un autre appareil.
    private static var directory: URL {
        guard let shared = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppGroupStore.suiteName) else {
            assertionFailure("App Group \(AppGroupStore.suiteName) inaccessible — vérifier les entitlements")
            return URL.applicationSupportDirectory
        }
        return shared
    }

    private init() {
        loadIfNeeded()
    }

    // MARK: - Écrans

    /// L'iPhone a envoyé un état : l'objectif est connu.
    var hasState: Bool { ledger.state != nil }

    func snapshot(at date: Date) -> HydrationSnapshot? { ledger.snapshot(at: date, calendar: calendar) }

    /// Les prises du jour, la plus récente d'abord.
    func drinks(at date: Date) -> [WatchDrink] { ledger.drinks(at: date, calendar: calendar) }

    func isWaiting(_ drink: UUID) -> Bool { ledger.isWaiting(drink) }

    // MARK: - Gestes

    /// - Returns: l'identifiant de la prise, pour l'annuler ; `nil` : rien n'est noté.
    @discardableResult
    func add(ml: Double, drinkID: String?) -> UUID? {
        var id: UUID?
        change { id = $0.add(ml: ml, drinkID: drinkID, now: Date()) }
        guard id != nil else { return nil }
        PhoneLink.shared.send(.gesture)
        return id
    }

    func remove(_ drink: UUID) {
        change { $0.remove(drink: drink) }
        PhoneLink.shared.send(.gesture)
    }

    // MARK: - Échanges

    func receive(_ state: WatchState) {
        change { $0.receive(state) }
    }

    /// Retour à l'écran : réessaie ce qui a pu échouer, et redessine la
    /// complication, ce que le système ne compte pas quand l'app est visible.
    func refresh() {
        loadIfNeeded()
        guard isLoaded else { return }
        if !isSaved { save() }
        publish(reloading: true)
    }

    private func change(_ edit: (inout WatchLedger) -> Void) {
        loadIfNeeded()
        guard isLoaded else { return }
        let now = Date()
        let shown = snapshot(at: now).map(WatchFace.init)
        edit(&ledger)
        save()
        publish(reloading: snapshot(at: now).map(WatchFace.init) != shown)
    }

    private func publish(reloading: Bool) {
        guard let snapshot = snapshot(at: Date()) else { return }
        AppGroupStore.write(snapshot)
        if reloading { WidgetCenter.shared.reloadAllTimelines() }
    }

    // MARK: - Disque

    private func loadIfNeeded() {
        guard !isLoaded, let saved = file.load() else { return }
        ledger = saved
        isLoaded = true
    }

    /// Disque plein : le geste reste en mémoire et part quand même.
    private func save() {
        do {
            try file.save(ledger)
            isSaved = true
        } catch {
            isSaved = false
            Self.logger.error("File de la montre non enregistrée: \(error.localizedDescription, privacy: .public)")
        }
    }
}
