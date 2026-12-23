//
//  HydrationStore.swift
//  HydroBar
//
//  Journal des prises, pile d'annulation et bascule de jour, sortis de
//  HydrationManager (AUDIT § P3-1). Ni interface, ni notifications, ni
//  UserDefaults : l'horloge et le calendrier sont injectés, ce qui rend tout
//  ceci testable et partageable avec l'app iPhone. `changes` alimente la
//  synchronisation iCloud ; ce qui vient d'iCloud entre par `applyRemote`.
//

import Foundation
import Combine

/// Pourquoi le journal refuse une écriture.
enum JournalRefusal: Error, Equatable {
    /// Le fichier ne se lit pas pour l'instant.
    case unavailable
    /// Écrit par une version plus récente de HydroBar.
    case newerVersion
}

final class HydrationStore {

    /// Chaque modification locale du journal, dans l'ordre où elle a lieu.
    /// L'événement part même si l'écriture disque a échoué : le journal en
    /// mémoire, lui, a bien changé. `applyRemote` n'émet rien.
    enum Change: Equatable {
        case added(IntakeEvent)
        /// Prises supprimées, et la date de leur pierre tombale.
        case removed([IntakeEvent], deletedAt: Date)
        /// Prises remises par une annulation, avec leur `restoredAt`.
        case restored([IntakeEvent])
        case merged(count: Int)
        case goalChanged(dayKey: String, goalMl: Double)
        /// Boissons perso créées, modifiées ou archivées.
        case drinksChanged([DrinkKind])
    }

    /// Ce qu'annuler veut dire, action par action.
    private enum UndoAction {
        /// Annuler retire cette prise.
        case added(UUID)
        /// Annuler remet ces prises (suppression à l'unité, ou reset du jour).
        case removed([IntakeEvent])
    }

    static let maxUndoDepth = 50

    private(set) var log: IntakeLog
    let calendar: Calendar
    let changes = PassthroughSubject<Change, Never>()
    /// Appelé quand l'écriture échoue. Le journal en mémoire reste à jour :
    /// mieux vaut un verre affiché qu'un verre perdu sans trace.
    var onSaveError: ((Error) -> Void)?

    private let persistence: IntakeLogStore?
    private let now: () -> Date
    /// La dernière écriture a échoué : le fichier est en retard sur la mémoire.
    private var hasUnsavedChanges = false
    private var undoStack: [UndoAction] = []
    /// Début de la journée à laquelle appartient la pile d'annulation.
    private var currentDay: Date

    init(log: IntakeLog = IntakeLog(), persistence: IntakeLogStore? = nil,
         // autoupdatingCurrent : l'app peut rester ouverte pendant un changement de fuseau horaire.
         calendar: Calendar = .autoupdatingCurrent, now: @escaping () -> Date = Date.init) {
        self.log = log
        self.persistence = persistence
        self.calendar = calendar
        self.now = now
        self.currentDay = calendar.startOfDay(for: now())
    }

    // MARK: - Lecture

    /// Le fichier existe mais ne se lit pas pour l'instant : le journal en
    /// mémoire est vide sans l'être vraiment. Rien ne s'écrit.
    private(set) var isUnavailable = false

    /// Journal indisponible, ou écrit par une version plus récente : rien ne
    /// le modifie.
    var isReadOnly: Bool { refusal != nil }

    /// `nil` : le journal s'écrit.
    var refusal: JournalRefusal? {
        if isUnavailable { return .unavailable }
        return log.isFromNewerVersion ? .newerVersion : nil
    }

    var canUndo: Bool { !undoStack.isEmpty }

    /// Part comptée du jour.
    var todayTotal: Double { log.total(on: now(), calendar: calendar) }

    /// Prises du jour, de la plus récente à la plus ancienne.
    var todayEvents: [IntakeEvent] { log.events(on: now(), calendar: calendar).reversed() }

    // MARK: - Journée

    /// Passe à la nouvelle journée si la date a changé. Il n'y a rien à
    /// archiver : les prises portent leur date. La bascule vide seulement la
    /// pile d'annulation. Appelée avant chaque écriture.
    /// - Returns: `true` si un changement de jour a eu lieu.
    @discardableResult
    func rollOverIfNewDay() -> Bool {
        let today = calendar.startOfDay(for: now())
        guard currentDay < today else { return false }
        currentDay = today
        undoStack.removeAll()
        return true
    }

    // MARK: - Écriture

    /// Une prise de `drink` : l'eau ne porte ni boisson ni coefficient, les
    /// autres copient le leur (coefficient figé, spec § 3.3).
    static func makeEvent(id: UUID = UUID(), amountMl: Double, date: Date, bottle: Int? = nil, drink: DrinkKind) -> IntakeEvent {
        let isWater = drink.id == DrinkCatalog.waterID
        return IntakeEvent(id: id, date: date, amountMl: amountMl, bottle: bottle,
                           drinkID: isWater ? nil : drink.id,
                           factor: isWater || drink.factor == 1 ? nil : drink.factor)
    }

    /// Ajoute une prise maintenant et note l'objectif du jour.
    @discardableResult
    func add(amountMl: Double, bottle: Int? = nil, drink: DrinkKind = DrinkCatalog.water,
             goalMl: Double) -> IntakeEvent? {
        rollOverIfNewDay()
        guard !isReadOnly, amountMl > 0, amountMl.isFinite else { return nil }
        let date = now()
        let event = Self.makeEvent(amountMl: amountMl, date: date, bottle: bottle, drink: drink)
        log.add(event)
        noteGoal(goalMl, on: date)
        pushUndo(.added(event.id))
        save()
        changes.send(.added(event))
        return event
    }

    /// Ajoute une prise oubliée, à une date passée. Une journée sans objectif
    /// noté prend `goalMl`.
    @discardableResult
    func addPast(amountMl: Double, at date: Date, drink: DrinkKind = DrinkCatalog.water,
                 goalMl: Double) -> IntakeEvent? {
        rollOverIfNewDay()
        guard !isReadOnly, amountMl > 0, amountMl.isFinite, date <= now() else { return nil }
        let event = Self.makeEvent(amountMl: amountMl, date: date, drink: drink)
        log.add(event)
        if log.goal(on: date, calendar: calendar) == nil {
            noteGoal(goalMl, on: date)
        }
        pushUndo(.added(event.id))
        save()
        changes.send(.added(event))
        return event
    }

    /// Applique une prise ajoutée depuis un widget, à l'heure du tap (jamais
    /// dans le futur, si l'horloge a reculé entre-temps). Une prise du jour
    /// note l'objectif du jour, comme `add` ; une prise d'un jour passé garde
    /// l'objectif de ce jour-là, comme `addPast`. Un niveau de gourde devient
    /// ce qui manque pour l'atteindre, `nil` s'il l'est déjà. La prise garde
    /// l'identifiant du tap : la même, relue après un arrêt, rend `nil`.
    /// - Parameter goalMl: l'objectif du jour de la prise, pas celui d'aujourd'hui.
    @discardableResult
    func addPending(_ drink: PendingDrink, goalMl: Double) -> IntakeEvent? {
        rollOverIfNewDay()
        let current = now()
        guard !isReadOnly, drink.amountMl > 0, drink.amountMl.isFinite, !hasNoted(drink) else { return nil }
        let date = min(drink.date, current)
        let kind = DrinkCatalog.resolve(drink.drinkID, custom: log.customDrinks)
        guard let intake = pendingIntake(drink, on: date) else { return nil }
        let event = Self.makeEvent(id: drink.id ?? UUID(), amountMl: intake.amountMl, date: date, bottle: intake.bottle, drink: kind)
        log.add(event)
        if calendar.isDate(date, inSameDayAs: current) || log.goal(on: date, calendar: calendar) == nil {
            noteGoal(goalMl, on: date)
        }
        pushUndo(.added(event.id))
        save()
        changes.send(.added(event))
        return event
    }

    /// La quantité d'une prise en attente. Pour un niveau de gourde, noté sans
    /// connaître le journal : la gourde en cours ce jour-là selon le journal
    /// relu, ou la suivante si elle était finie.
    private func pendingIntake(_ drink: PendingDrink, on date: Date) -> (bottle: Int?, amountMl: Double)? {
        guard let noted = drink.bottle else { return (nil, drink.amountMl) }
        guard let capacityMl = drink.bottleCapacityMl, capacityMl.isFinite, capacityMl > 0 else {
            // Entrée sans contenance : on ne sait pas si la gourde était finie.
            let drunk = Bottle.drunkMl(events: log.events, bottle: noted, on: date, calendar: calendar)
            return Bottle.amountToReach(fraction: 1, drunkMl: drunk, capacityMl: drink.amountMl).map { (noted, $0) }
        }
        let bottle = Bottle.current(stored: noted, events: log.events, on: date, calendar: calendar)
        let drunk = Bottle.drunkMl(events: log.events, bottle: bottle, on: date, calendar: calendar)
        return Bottle.next(toward: drink.amountMl / capacityMl, bottle: bottle, drunkMl: drunk, capacityMl: capacityMl)
            .map { ($0.bottle, $0.amountMl) }
    }

    /// Applique des prises en attente, chacune jugée sur l'objectif de son
    /// jour : une prise d'hier lue ce matin ne donne pas à hier l'objectif
    /// d'aujourd'hui. Chacune quitte la file une fois le journal écrit, même
    /// si elle n'y ajoute rien (déjà notée, niveau déjà atteint). Si le disque
    /// refuse, une prise notée y reste, et l'appel suivant réessaie d'écrire.
    /// - Parameters:
    ///   - drinks: `waitingDrinks(in:)`, sur la même file.
    ///   - goalOn: l'objectif prévu pour la journée d'une date.
    @discardableResult
    func applyPending(_ drinks: [PendingDrink], from queue: PendingDrinkQueue, goalOn: (Date) -> Double) -> [IntakeEvent] {
        guard !isReadOnly else { return [] }
        if hasUnsavedChanges { save() }
        return drinks.compactMap { drink in
            let event = addPending(drink, goalMl: goalOn(min(drink.date, now())))
            // Seule une prise vivante et pas encore écrite attend. Un niveau
            // déjà atteint se rejouerait sur la gourde suivante ; une prise
            // supprimée reviendrait après un arrêt.
            if let id = drink.id, !(hasUnsavedChanges && log.events.contains { $0.id == id }) {
                queue.remove(id: id)
            }
            return event
        }
    }

    /// Les prises du widget à appliquer, dans l'ordre des taps. Elles restent
    /// dans la file jusqu'à `applyPending` : un arrêt entre les deux ne les
    /// perd pas, et leur identifiant évite de les noter deux fois. Seules les
    /// entrées sans identifiant en sortent dès maintenant : rien ne dirait, au
    /// relancement, qu'elles sont déjà notées. Journal en lecture seule : la
    /// file reste intacte, elles attendent une version qui sait l'écrire.
    /// - Parameter recovering: `JournalRecovery.mayReturnDrinks`. Une boisson
    ///   perso inconnue reste alors dans la file, sinon elle deviendrait de
    ///   l'eau pour de bon.
    func waitingDrinks(in queue: PendingDrinkQueue, recovering: Bool = false) -> [PendingDrink] {
        guard !isReadOnly else { return [] }
        let waits = { recovering && self.waitsForItsDrink($0) }
        let unidentified = queue.consume(now: now(), keeping: { $0.id != nil || waits($0) })
        let identified = queue.waiting.filter { $0.id != nil && !waits($0) }
        return (identified + unidentified).sorted { $0.date < $1.date }
    }

    /// Cette prise du widget est déjà au journal, ou l'a été avant d'être
    /// supprimée. Encore dans la file, elle attend l'écriture du fichier, ou
    /// l'app s'est arrêtée avant de l'en retirer.
    func hasNoted(_ drink: PendingDrink) -> Bool {
        guard let id = drink.id else { return false }
        return log.deletedIDs[id.uuidString] != nil || log.events.contains { $0.id == id }
    }

    /// Écart en valeur absolue : au plus un jour après la touche. Une touche
    /// datée du futur (l'horloge avançait) peut attendre jusqu'à deux jours,
    /// un avant sa date et un après ; plus loin dans le futur, elle n'attend pas.
    private func waitsForItsDrink(_ drink: PendingDrink) -> Bool {
        guard let id = drink.drinkID, !DrinkCatalog.isKnown(id, custom: log.customDrinks) else { return false }
        return abs(now().timeIntervalSince(drink.date)) < JournalRecovery.longestWait
    }

    /// Pose l'objectif d'une journée seulement s'il change (ou n'existe pas) :
    /// logguer une boisson ne doit pas redater un objectif réglé ailleurs. Un
    /// jour passé reçoit l'objectif par défaut sans date : le début du jour ici
    /// peut être plus récent qu'un réglage réel fait dans un autre fuseau.
    private func noteGoal(_ goalMl: Double, on date: Date) {
        let key = IntakeLog.dayKey(for: date, calendar: calendar)
        let previous = log.dayGoal(forKey: key)
        guard previous?.ml != goalMl else { return }
        let isToday = calendar.isDate(date, inSameDayAs: now())
        let setAt = isToday ? now().after(previous?.setAt) : DayGoal.unknownDate
        log.setGoal(goalMl, on: date, calendar: calendar, setAt: setAt)
    }

    @discardableResult
    func remove(id: UUID) -> IntakeEvent? {
        rollOverIfNewDay()
        let deletedAt = now().wholeSeconds
        guard !isReadOnly, let removed = log.remove(id: id, at: deletedAt) else { return nil }
        pushUndo(.removed([removed]))
        save()
        changes.send(.removed([removed], deletedAt: deletedAt))
        return removed
    }

    /// « Annuler la dernière boisson » : la prise la plus récente du jour, quel
    /// que soit l'appareil ou l'ordre des gestes. Un total repris de la v1
    /// n'est pas une boisson.
    @discardableResult
    func removeLatestToday() -> IntakeEvent? {
        rollOverIfNewDay()
        guard let latest = log.events(on: now(), calendar: calendar).last(where: { !$0.isAggregate }) else { return nil }
        return remove(id: latest.id)
    }

    /// Retire les prises du jour. Annulable : l'annulation les remet toutes.
    @discardableResult
    func resetToday() -> [IntakeEvent] {
        rollOverIfNewDay()
        guard !isReadOnly else { return [] }
        let deletedAt = now().wholeSeconds
        let removed = log.removeEvents(on: now(), calendar: calendar, at: deletedAt)
        guard !removed.isEmpty else { return [] }
        pushUndo(.removed(removed))
        save()
        changes.send(.removed(removed, deletedAt: deletedAt))
        return removed
    }

    /// Annule la dernière action du jour.
    /// - Returns: `false` si la pile est vide.
    @discardableResult
    func undo() -> Bool {
        rollOverIfNewDay()
        guard !isReadOnly, let action = undoStack.popLast() else { return false }
        let stamp = now().wholeSeconds
        switch action {
        case .added(let id):
            if let removed = log.remove(id: id, at: stamp) {
                changes.send(.removed([removed], deletedAt: stamp))
            }
        case .removed(let events):
            let back = log.restore(events, at: stamp)
            changes.send(.restored(back))
        }
        save()
        return true
    }

    /// Fusionne une sauvegarde : seules les prises absentes sont ajoutées, et
    /// une prise supprimée ici ne revient pas. Copie du journal impossible :
    /// tout est fusionné, un total v1 en double reste visible.
    /// - Returns: le nombre de prises ajoutées.
    @discardableResult
    func importBackup(_ backup: IntakeLog) -> Int {
        guard !isReadOnly else { return 0 }
        var merged = log
        let added = merged.merge(backup, keepingCopy: keepCopyBeforeDedup)
        guard added > 0 || merged != log else { return 0 }
        log = merged
        save()
        changes.send(.merged(count: added))
        return added
    }

    /// Note l'objectif du jour : une journée se juge contre l'objectif qu'elle avait.
    func setTodayGoal(_ goalMl: Double) {
        guard !isReadOnly else { return }
        let date = now()
        noteGoal(goalMl, on: date)
        save()
        changes.send(.goalChanged(dayKey: IntakeLog.dayKey(for: date, calendar: calendar), goalMl: goalMl))
    }

    // MARK: - Boissons perso

    /// Crée ou modifie une boisson perso (nom validé, coefficient ramené au pas).
    /// - Returns: la boisson enregistrée, `nil` si elle est refusée.
    @discardableResult
    func saveCustomDrink(_ drink: DrinkKind) -> DrinkKind? {
        guard !isReadOnly, !drink.isBuiltIn, let name = DrinkCatalog.validatedName(drink.name) else { return nil }
        var saved = drink
        saved.name = name
        saved.factor = DrinkCatalog.snappedFactor(drink.factor)
        saved.modifiedAt = now().after(log.customDrinks.first { $0.id == drink.id }?.modifiedAt)
        log.upsertCustomDrink(saved)
        save()
        changes.send(.drinksChanged([saved]))
        return saved
    }

    /// « Supprimer » une boisson perso l'archive : les prises passées la gardent.
    @discardableResult
    func archiveCustomDrink(id: String) -> DrinkKind? {
        guard var drink = log.customDrinks.first(where: { $0.id == id }), !drink.archived else { return nil }
        drink.archived = true
        return saveCustomDrink(drink)
    }

    // MARK: - Réception (synchro)

    /// Remplace le journal par sa version fusionnée avec iCloud. N'émet aucun
    /// changement (sinon la synchro renverrait ce qu'elle vient de recevoir)
    /// et ne touche pas la pile d'annulation. Refusé si ce store est en
    /// lecture seule, ou si le journal reçu vient d'une version plus récente :
    /// l'écrire en v3 perdrait ce que cette version ne comprend pas.
    /// - Returns: `false` si rien n'a changé.
    @discardableResult
    func applyRemote(_ newLog: IntakeLog) -> Bool {
        guard !isReadOnly, !newLog.isFromNewerVersion, newLog != log else { return false }
        rollOverIfNewDay()
        log = newLog
        save()
        return true
    }

    /// Remplace le journal entier (chargement, migration, données de debug).
    /// Vide la pile d'annulation et n'émet aucun changement.
    func replaceLog(_ newLog: IntakeLog, persist: Bool) {
        isUnavailable = false
        log = newLog
        hasUnsavedChanges = false
        undoStack.removeAll()
        if persist { save() }
    }

    /// Le fichier ne se lit pas pour l'instant. Seul `replaceLog` en sort,
    /// une fois le journal relu.
    func markUnavailable() {
        log = IntakeLog()
        undoStack.removeAll()
        isUnavailable = true
    }

    /// Écrit le journal tout de suite : une écriture différée exposerait le
    /// dernier verre à un crash.
    func save() {
        guard let persistence, !isReadOnly else { return }
        do {
            try persistence.save(log)
            hasUnsavedChanges = false
        } catch {
            hasUnsavedChanges = true
            onSaveError?(error)
        }
    }

    // MARK: - Historique v1

    /// Journal doublé par deux migrations v1 avant cette version. Ne s'annule
    /// pas : ce n'est pas une action de l'utilisateur.
    /// - Parameter keepingCopy: appelé seulement s'il y a quelque chose à
    ///   retirer ; `false` reporte la réparation.
    @discardableResult
    func collapseLegacyDuplicates(keepingCopy: () -> Bool) -> Int {
        guard !isReadOnly else { return 0 }
        var repaired = log
        let removed = repaired.collapseLegacyAggregates(keepingCopy: keepingCopy)
        guard !removed.isEmpty else { return 0 }
        log = repaired
        save()
        // Désigne les fiches à envoyer : la date qui part est celle de la
        // pierre tombale du journal.
        changes.send(.removed(removed, deletedAt: now().wholeSeconds))
        return removed.count
    }

    /// À appeler avant de retirer un total v1 en double : garde le journal tel
    /// qu'il est sur le disque, une seule fois.
    /// - Returns: `false` si la copie est impossible ; le double reste alors.
    func keepCopyBeforeDedup() -> Bool {
        persistence?.keepCopy(named: IntakeLogStore.beforeDedupFileName) ?? true
    }

    // MARK: - Clés de jour

    /// Range les objectifs sous leur clé grégorienne (`DayKey`). N'émet aucun
    /// changement : au lancement, la synchro n'écoute pas encore.
    /// - Parameters:
    ///   - keepingCopy: appelé seulement s'il y a quelque chose à convertir ;
    ///     `false` reporte la réparation.
    ///   - beforeSaving: les clés dont l'objectif change, à envoyer. Avant
    ///     l'écriture : un arrêt entre les deux ne les oublie pas.
    @discardableResult
    func repairDayKeys(now: Date, keepingCopy: () -> Bool, beforeSaving: ([String]) -> Void) -> Bool {
        guard !isReadOnly else { return false }
        var repaired = log
        guard repaired.repairDayKeys(calendar: calendar, now: now), keepingCopy() else { return false }
        beforeSaving(repaired.dailyGoals.filter { log.dailyGoals[$0.key] != $0.value }.keys.sorted())
        log = repaired
        save()
        return true
    }

    /// Garde le journal tel qu'il est sur le disque, une seule fois.
    func keepCopyBeforeDayKeys() -> Bool {
        persistence?.keepCopy(named: IntakeLogStore.beforeDayKeysFileName) ?? true
    }

    // MARK: - Annulation

    private func pushUndo(_ action: UndoAction) {
        undoStack.append(action)
        if undoStack.count > Self.maxUndoDepth {
            undoStack.removeFirst()
        }
    }
}
