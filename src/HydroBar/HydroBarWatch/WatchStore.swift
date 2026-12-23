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
    /// Ce qu'on peut montrer.
    enum Status {
        /// Le fichier ne se lit pas avant le premier déverrouillage de la
        /// montre : ne rien affirmer.
        case unreadable
        /// L'iPhone n'a encore rien envoyé : l'objectif est inconnu.
        case noState
        case ready
    }

    static let shared = WatchStore()

    private static let logger = Logger(subsystem: "com.adxcool.HydroBar", category: "watch")

    /// `nil` tant que le fichier ne se lit pas : d'ici là, rien ne change ni
    /// ne s'écrit.
    @Published private(set) var ledger: WatchLedger?

    /// Noté hors de l'écran, qui ne l'a pas encore vu.
    @Published private(set) var undoLater: WatchUndoLater?

    private let file = WatchLedgerFile(directory: WatchStore.directory)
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

    var status: Status {
        guard let ledger else { return .unreadable }
        return ledger.state == nil ? .noState : .ready
    }

    /// Ce que la complication montre en ce moment.
    var face: WatchFace? {
        let now = Date()
        return snapshot(at: now).map { WatchFace($0, at: now, calendar: calendar) }
    }

    func snapshot(at date: Date) -> HydrationSnapshot? { ledger?.snapshot(at: date, calendar: calendar) }

    /// Les prises du jour, la plus récente d'abord.
    func drinks(at date: Date) -> [WatchDrink] { ledger?.drinks(at: date, calendar: calendar) ?? [] }

    func isWaiting(_ drink: UUID) -> Bool { ledger?.isWaiting(drink) ?? false }

    // MARK: - Gestes

    /// - Returns: l'identifiant de la prise, pour l'annuler ; `nil` : rien n'est noté.
    @discardableResult
    func add(ml: Double, drinkID: String?) -> UUID? {
        var id: UUID?
        change { id = $0.add(ml: ml, drinkID: drinkID, now: Date()) }
        guard id != nil else { return nil }
        undoLater = nil
        PhoneLink.shared.send(.gesture)
        return id
    }

    /// Siri et le bouton Action. Contrairement à `add`, rien n'est noté si le
    /// disque refuse : la réponse le dit, et la personne recommencera.
    func addFirstKey(_ request: WatchQuickAdd.Request) throws -> WatchDrink {
        loadIfNeeded()
        let shown = face
        let noted = try WatchQuickAdd.note(request, in: ledger, calendar: calendar, save: write)
        ledger = noted.ledger
        publish(reloading: face != shown)
        undoLater = WatchUndoLater(drink: noted.drink.id, notedAt: .now)
        PhoneLink.shared.send(.gesture)
        return noted.drink
    }

    func answer(for drink: WatchDrink, at date: Date) -> WatchQuickAdd.Answer? {
        ledger.flatMap { WatchQuickAdd.answer(for: drink, in: $0, at: date, calendar: calendar) }
    }

    /// L'écran prend le relais : une seule fois.
    func takeUndoLater() -> WatchUndoLater? {
        guard let later = undoLater else { return nil }
        undoLater = nil
        return later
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
        guard let ledger else { return }
        if !isSaved { save(ledger) }
        publish(reloading: true)
    }

    private func change(_ edit: (inout WatchLedger) -> Void) {
        loadIfNeeded()
        guard var edited = ledger else { return }
        let shown = face
        edit(&edited)
        ledger = edited
        save(edited)
        publish(reloading: face != shown)
    }

    private func publish(reloading: Bool) {
        guard let snapshot = snapshot(at: Date()) else { return }
        AppGroupStore.write(snapshot)
        guard reloading else { return }
        WidgetCenter.shared.reloadTimelines(ofKind: WatchGlance.kind)
        // Objectif atteint ou non : sa place dans la pile intelligente en dépend.
        WidgetCenter.shared.invalidateRelevance(ofKind: WatchGlance.kind)
    }

    // MARK: - Disque

    private func loadIfNeeded() {
        guard ledger == nil, let saved = file.load() else { return }
        ledger = saved
    }

    /// Disque plein : le geste reste en mémoire et part quand même.
    private func save(_ ledger: WatchLedger) {
        do {
            try write(ledger)
        } catch {
            isSaved = false
        }
    }

    private func write(_ ledger: WatchLedger) throws {
        do {
            try file.save(ledger)
            isSaved = true
        } catch {
            Self.logger.error("File de la montre non enregistrée: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }
}
