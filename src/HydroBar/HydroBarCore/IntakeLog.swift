//
//  IntakeLog.swift
//  HydroBar
//
//  Journal des prises : un événement par verre, au lieu d'un total par jour
//  (roadmap F5). Le total d'une journée devient une agrégation, pas une donnée
//  stockée — ce qui supprime toute la classe de bugs où un total en cache était
//  réécrit sur la mauvaise journée (cf. AUDIT § R3-1, R3-5).
//
//  Version 3 (synchro et boissons, spec § 4) : chaque prise porte sa boisson et
//  son coefficient, les objectifs du jour sont datés, les suppressions laissent
//  une pierre tombale, et les boissons perso vivent dans le journal.
//
//  Ce fichier est pur : aucune lecture de Date(), de UserDefaults ni du disque.
//  La persistance est dans `IntakeLogStore`.
//

import Foundation

// MARK: - Événement

struct IntakeEvent: Codable, Identifiable, Hashable {
    let id: UUID
    let date: Date
    /// Volume bu. Les bornes de saisie (`HydrationLimits`) portent sur lui.
    let amountMl: Double
    /// Journée reprise de l'ancien format, qui ne stockait qu'un total : ce n'est
    /// pas une prise réelle, et elle est datée à midi plutôt que d'inventer une
    /// répartition dans la journée.
    let isAggregate: Bool
    /// Numéro de la gourde du jour (mode gourde), `nil` pour une prise ordinaire.
    let bottle: Int?
    /// Boisson, `nil` pour l'eau.
    let drinkID: String?
    /// Coefficient copié au moment de la saisie, `nil` pour 1. Modifier une
    /// boisson ne réécrit donc jamais l'historique.
    let factor: Double?
    /// Date de la dernière annulation d'une suppression : elle bat une pierre
    /// tombale plus ancienne reçue d'un autre appareil.
    let restoredAt: Date?

    init(id: UUID = UUID(), date: Date, amountMl: Double, isAggregate: Bool = false, bottle: Int? = nil,
         drinkID: String? = nil, factor: Double? = nil, restoredAt: Date? = nil) {
        self.id = id
        self.date = date
        self.amountMl = amountMl
        self.isAggregate = isAggregate
        self.bottle = bottle
        self.drinkID = drinkID
        self.factor = factor
        self.restoredAt = restoredAt
    }

    /// Part comptée : c'est elle qu'additionnent l'objectif, l'anneau, l'allure,
    /// les rappels, la série et les statistiques. Jamais `amountMl`.
    var hydratedMl: Double { amountMl * (factor ?? 1) }

    func withRestoredAt(_ date: Date?) -> IntakeEvent {
        IntakeEvent(id: id, date: self.date, amountMl: amountMl, isAggregate: isAggregate, bottle: bottle,
                    drinkID: drinkID, factor: factor, restoredAt: date)
    }

    private enum CodingKeys: String, CodingKey {
        case id, date, amountMl, isAggregate, bottle, drinkID, factor, restoredAt
    }

    // `isAggregate` est facultatif à la lecture : un fichier importé écrit à la
    // main, ou par un futur outil, n'a pas à le préciser. Les champs de la v3
    // sont absents des fichiers v2.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        date = try container.decode(Date.self, forKey: .date)
        amountMl = try container.decode(Double.self, forKey: .amountMl)
        isAggregate = try container.decodeIfPresent(Bool.self, forKey: .isAggregate) ?? false
        bottle = try container.decodeIfPresent(Int.self, forKey: .bottle)
        drinkID = try container.decodeIfPresent(String.self, forKey: .drinkID)
        factor = try container.decodeIfPresent(Double.self, forKey: .factor)
        restoredAt = try container.decodeIfPresent(Date.self, forKey: .restoredAt)
    }
}

extension Sequence where Element == IntakeEvent {
    /// Somme des parts comptées. Le seul endroit, avec `totalVolumeMl`, où
    /// l'on additionne des prises (test `noCodeSumsTheVolumeOutsideIntakeLog`).
    var totalHydratedMl: Double { reduce(0) { $0 + $1.hydratedMl } }
    /// Somme des volumes bus (niveau de la gourde, colonne `volume_ml` du CSV).
    var totalVolumeMl: Double { reduce(0) { $0 + $1.amountMl } }
}

extension Date {
    /// Arrondie à la seconde : le fichier (ISO 8601) n'en garde pas plus, et
    /// un tampon doit se comparer égal avant et après une relecture.
    var wholeSeconds: Date { Date(timeIntervalSinceReferenceDate: timeIntervalSinceReferenceDate.rounded(.down)) }

    /// Maintenant, à la seconde, mais jamais avant `previous` : une horloge
    /// en retard sur l'autre appareil ne doit pas faire perdre un geste plus
    /// récent.
    func after(_ previous: Date?) -> Date {
        max(wholeSeconds, previous?.addingTimeInterval(1).wholeSeconds ?? .distantPast)
    }
}

// MARK: - Journal

struct IntakeLog: Codable, Equatable {
    static let currentVersion = 3

    /// Version lue sur le disque. L'écriture se fait toujours en
    /// `currentVersion`, sauf pour un journal plus récent, qui n'est jamais écrit.
    private(set) var version: Int = IntakeLog.currentVersion
    /// Triés par date croissante.
    private(set) var events: [IntakeEvent] = []
    /// Objectif de chaque journée, par clé `yyyy-MM-dd` (`DayKey`).
    /// Une journée se juge contre l'objectif qu'elle avait, pas contre l'actuel.
    private(set) var dailyGoals: [String: DayGoal] = [:]
    /// Pierres tombales : UUID d'une prise supprimée → date de suppression.
    /// Gardées sans limite (quelques Ko par an).
    private(set) var deletedIDs: [String: Date] = [:]
    /// Boissons perso, archivées comprises, dans l'ordre canonique
    /// (`precedesCanonically`) : deux appareils qui ont les mêmes boissons ont
    /// la même liste, quel que soit l'ordre d'arrivée. Les sélecteurs
    /// l'affichent tel quel, sans autre tri.
    private(set) var customDrinks: [DrinkKind] = []

    init(events: [IntakeEvent] = [], dailyGoals: [String: DayGoal] = [:],
         deletedIDs: [String: Date] = [:], customDrinks: [DrinkKind] = []) {
        self.events = events.sorted { $0.date < $1.date }
        self.dailyGoals = dailyGoals
        self.deletedIDs = deletedIDs
        self.customDrinks = customDrinks.sorted(by: Self.precedesCanonically)
    }

    /// Écrit par une version plus récente de HydroBar : lecture seule.
    var isFromNewerVersion: Bool { version > Self.currentVersion }

    /// Journal vide qui porte la version d'un fichier illisible par cette
    /// version : l'app reste en lecture seule et n'écrit rien.
    static func placeholder(forNewerVersion version: Int) -> IntakeLog {
        var log = IntakeLog()
        log.version = version
        return log
    }

    private struct LossyDrink: Decodable {
        let drink: DrinkKind?
        init(from decoder: Decoder) throws { drink = try? DrinkKind(from: decoder) }
    }

    private struct LossyEvent: Decodable {
        let event: IntakeEvent?
        init(from decoder: Decoder) throws { event = try? IntakeEvent(from: decoder) }
    }

    private static func decodeEvents(_ container: KeyedDecodingContainer<CodingKeys>,
                                     report: LossyIntakeReport?) throws -> [IntakeEvent] {
        guard let report else { return try container.decode([IntakeEvent].self, forKey: .events) }
        let items = try container.decode([LossyEvent].self, forKey: .events)
        let events = items.compactMap(\.event)
        report.skipped = items.count - events.count
        return events
    }

    private enum CodingKeys: String, CodingKey {
        case version, events, dailyGoals, deletedIDs, customDrinks
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 2
        let report = decoder.userInfo[.lossyIntakes] as? LossyIntakeReport
        events = try Self.decodeEvents(container, report: report).sorted { $0.date < $1.date }
        dailyGoals = try container.decodeIfPresent([String: DayGoal].self, forKey: .dailyGoals) ?? [:]
        deletedIDs = try container.decodeIfPresent([String: Date].self, forKey: .deletedIDs) ?? [:]
        // Une boisson mal formée est ignorée : elle ne doit pas faire mettre
        // tout le journal de côté.
        // Un fichier d'une version précédente est remis dans l'ordre canonique.
        customDrinks = (try container.decodeIfPresent([LossyDrink].self, forKey: .customDrinks) ?? [])
            .compactMap(\.drink)
            .sorted(by: Self.precedesCanonically)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(max(version, Self.currentVersion), forKey: .version)
        try container.encode(events, forKey: .events)
        try container.encode(dailyGoals, forKey: .dailyGoals)
        try container.encode(deletedIDs, forKey: .deletedIDs)
        try container.encode(customDrinks, forKey: .customDrinks)
    }

    // MARK: Clé de journée

    static func dayKey(for date: Date, calendar: Calendar) -> String {
        DayKey.string(for: date, calendar: calendar)
    }

    // MARK: Lecture

    func events(on day: Date, calendar: Calendar) -> [IntakeEvent] {
        events.filter { calendar.isDate($0.date, inSameDayAs: day) }
    }

    /// Part comptée de la journée.
    func total(on day: Date, calendar: Calendar) -> Double {
        events(on: day, calendar: calendar).totalHydratedMl
    }

    func goal(on day: Date, calendar: Calendar) -> Double? {
        dailyGoals[Self.dayKey(for: day, calendar: calendar)]?.ml
    }

    func dayGoal(forKey key: String) -> DayGoal? {
        dailyGoals[key]
    }

    var lastEvent: IntakeEvent? { events.last }

    /// Une entrée par journée ayant au moins une prise, triées par date, en
    /// part comptée. Une journée sans objectif enregistré prend `defaultGoal`.
    func dailyEntries(calendar: Calendar, defaultGoal: Double) -> [HistoryEntry] {
        let totals = Dictionary(grouping: events) { calendar.startOfDay(for: $0.date) }
            .mapValues(\.totalHydratedMl)
        return totals.keys.sorted().map { day in
            HistoryEntry(date: day,
                         amountMl: totals[day] ?? 0,
                         targetMl: goal(on: day, calendar: calendar) ?? defaultGoal)
        }
    }

    /// Volume bu par journée (début de journée -> ml), pour la colonne
    /// `volume_ml` du CSV.
    func dailyVolumes(calendar: Calendar) -> [Date: Double] {
        Dictionary(grouping: events) { calendar.startOfDay(for: $0.date) }.mapValues(\.totalVolumeMl)
    }

    // MARK: Écriture

    mutating func add(_ event: IntakeEvent) {
        // Insertion à sa place : un import ou un widget peuvent livrer un
        // événement plus ancien que le dernier.
        let index = events.firstIndex { $0.date > event.date } ?? events.endIndex
        events.insert(event, at: index)
    }

    /// Retire un événement, pose sa pierre tombale et le renvoie, pour qu'il
    /// puisse être restauré.
    @discardableResult
    mutating func remove(id: UUID, at deletedAt: Date) -> IntakeEvent? {
        guard let index = events.firstIndex(where: { $0.id == id }) else { return nil }
        // Jamais avant la restauration qu'on retire : `restoredAt` peut être une
        // seconde dans le futur, et une pierre tombale plus ancienne perdrait.
        deletedIDs[id.uuidString] = max(deletedAt, events[index].restoredAt ?? deletedAt)
        return events.remove(at: index)
    }

    /// Retire toutes les prises d'une journée et les renvoie.
    @discardableResult
    mutating func removeEvents(on day: Date, calendar: Calendar, at deletedAt: Date) -> [IntakeEvent] {
        let removed = events(on: day, calendar: calendar)
        for event in removed { remove(id: event.id, at: deletedAt) }
        return removed
    }

    /// Remet des événements retirés (annulation). Ignore ceux déjà présents.
    /// La restauration est datée au moins une seconde après la suppression,
    /// pour gagner contre la pierre tombale déjà partie vers les autres appareils.
    /// - Returns: les prises remises, avec leur `restoredAt`.
    @discardableResult
    mutating func restore(_ restored: [IntakeEvent], at date: Date) -> [IntakeEvent] {
        let existing = Set(events.map(\.id))
        var back: [IntakeEvent] = []
        for event in restored where !existing.contains(event.id) {
            let key = event.id.uuidString
            let stamp = max(date, (deletedIDs[key] ?? .distantPast).addingTimeInterval(1))
            deletedIDs[key] = nil
            let revived = event.withRestoredAt(stamp)
            add(revived)
            back.append(revived)
        }
        return back
    }

    mutating func setGoal(_ goalMl: Double, on day: Date, calendar: Calendar,
                          setAt: Date) {
        dailyGoals[Self.dayKey(for: day, calendar: calendar)] = DayGoal(ml: goalMl, setAt: setAt)
    }

    /// Clés écrites dans le calendrier de l'utilisateur par les premières
    /// versions. - Returns: `true` si quelque chose a changé.
    mutating func repairDayKeys(calendar: Calendar, now: Date) -> Bool {
        var changed = false
        for (key, goal) in dailyGoals {
            guard let better = DayKey.repaired(key, calendar: calendar, now: now) else { continue }
            dailyGoals[key] = nil
            mergeGoal(goal, forKey: better)
            changed = true
        }
        return changed
    }

    /// Ajoute ou remplace une boisson perso (même identifiant), puis remet la
    /// liste dans l'ordre canonique (un renommage la déplace).
    mutating func upsertCustomDrink(_ drink: DrinkKind) {
        if let index = customDrinks.firstIndex(where: { $0.id == drink.id }) {
            customDrinks[index] = drink
        } else {
            customDrinks.append(drink)
        }
        customDrinks.sort(by: Self.precedesCanonically)
    }

    /// Retire des boissons perso (import d'un fichier extérieur). L'ordre
    /// canonique reste.
    mutating func removeCustomDrinks(where shouldRemove: (DrinkKind) -> Bool) {
        customDrinks.removeAll(where: shouldRemove)
    }

    /// Ordre canonique des boissons perso : le nom sans casse ni accent, puis
    /// l'identifiant. Sans locale, pour que tous les appareils trient pareil.
    static func precedesCanonically(_ lhs: DrinkKind, _ rhs: DrinkKind) -> Bool {
        switch lhs.name.compare(rhs.name, options: [.caseInsensitive, .diacriticInsensitive]) {
        case .orderedAscending: return true
        case .orderedDescending: return false
        case .orderedSame: return lhs.id < rhs.id
        }
    }

    // MARK: Fusion (import et synchro)

    /// Fusionne l'état d'une prise connu ailleurs.
    ///
    /// - Parameters:
    ///   - incoming: la prise, si l'autre côté l'a vivante (éventuellement restaurée).
    ///   - deletedAt: la date de suppression connue de l'autre côté.
    ///
    /// La suppression gagne toujours, sauf contre une restauration plus
    /// récente. Les deux côtés finissent avec le même état.
    @discardableResult
    mutating func mergeIntake(id: UUID, incoming: IntakeEvent?, deletedAt remoteDeletedAt: Date?) -> IntakeMergeResult {
        let key = id.uuidString
        let localIndex = events.firstIndex { $0.id == id }
        let localEvent = localIndex.map { events[$0] }
        let localDeletedAt = deletedIDs[key]
        let deletedAt = [localDeletedAt, remoteDeletedAt].compactMap { $0 }.max()
        let restoredAt = [localEvent?.restoredAt, incoming?.restoredAt].compactMap { $0 }.max()
        let body = localEvent ?? incoming
        var result = IntakeMergeResult()

        let isAlive: Bool
        if let deletedAt {
            isAlive = body != nil && (restoredAt.map { $0 > deletedAt } ?? false)
        } else {
            isAlive = body != nil
        }

        if isAlive, let body {
            let merged = body.withRestoredAt(restoredAt)
            if localDeletedAt != nil {
                deletedIDs[key] = nil
                result.changed = true
            }
            if let localIndex {
                if events[localIndex].restoredAt != restoredAt {
                    events[localIndex] = merged
                    result.changed = true
                }
            } else {
                add(merged)
                result.changed = true
                result.added = merged
            }
            let remoteAlive = incoming != nil && remoteDeletedAt == nil
            result.remoteIsStale = !remoteAlive || incoming?.restoredAt != restoredAt
        } else if let deletedAt {
            if let localIndex {
                events.remove(at: localIndex)
                result.changed = true
            }
            if localDeletedAt != deletedAt {
                deletedIDs[key] = deletedAt
                result.changed = true
            }
            result.remoteIsStale = remoteDeletedAt != deletedAt
        }
        return result
    }

    /// L'objectif le plus récent gagne (`DayGoal.wins(over:)`).
    @discardableResult
    mutating func mergeGoal(_ incoming: DayGoal, forKey key: String) -> MergeOutcome {
        guard let local = dailyGoals[key] else {
            dailyGoals[key] = incoming
            return .tookIncoming
        }
        if local == incoming { return .identical }
        if incoming.wins(over: local) {
            dailyGoals[key] = incoming
            return .tookIncoming
        }
        return .keptLocal
    }

    /// La boisson perso la plus récente gagne ; à égalité, la plus grande clé de tri.
    @discardableResult
    mutating func mergeCustomDrink(_ incoming: DrinkKind) -> MergeOutcome {
        guard !incoming.isBuiltIn else { return .identical }
        guard let local = customDrinks.first(where: { $0.id == incoming.id }) else {
            upsertCustomDrink(incoming)
            return .tookIncoming
        }
        if local == incoming { return .identical }
        let incomingWins = incoming.modifiedAt != local.modifiedAt
            ? incoming.modifiedAt > local.modifiedAt
            : Self.tieKey(incoming) > Self.tieKey(local)
        guard incomingWins else { return .keptLocal }
        upsertCustomDrink(incoming)
        return .tookIncoming
    }

    /// Les traits n'y entrent que s'il y en a : la clé d'une boisson sans
    /// trait reste celle des versions précédentes (même départage partout).
    private static func tieKey(_ drink: DrinkKind) -> String {
        let traits = drink.traits.isEmpty ? "" : "|\(drink.traits.rawValue)"
        return "\(drink.archived)|\(drink.name)|\(drink.symbol)|\(drink.tint)|\(drink.factor)" + traits
    }

    /// Fusionne une sauvegarde : prises, pierres tombales, objectifs (le plus
    /// récent gagne) et boissons perso. Les identifiants rendent l'opération
    /// idempotente : importer deux fois la même sauvegarde ne compte rien en
    /// double, et une prise supprimée ici ne revient pas.
    ///
    /// - Parameter keepingCopy: appelé seulement si la fusion laisse un total
    ///   v1 en double ; le double n'est retiré que si le journal est copié.
    /// - Returns: le nombre de prises ajoutées. Un total v1 remplacé par sa
    ///   copie ne compte pas.
    @discardableResult
    mutating func merge(_ other: IntakeLog, keepingCopy: () -> Bool = { false }) -> Int {
        let before = Set(events.map(\.id))
        for event in other.events {
            mergeIntake(id: event.id, incoming: event, deletedAt: nil)
        }
        for (key, date) in other.deletedIDs {
            guard let id = UUID(uuidString: key) else { continue }
            mergeIntake(id: id, incoming: nil, deletedAt: date)
        }
        for (key, goal) in other.dailyGoals {
            mergeGoal(goal, forKey: key)
        }
        for drink in other.customDrinks {
            mergeCustomDrink(drink)
        }
        let replaced = collapseLegacyAggregates(keepingCopy: keepingCopy).filter { before.contains($0.id) }.count
        return max(events.filter { !before.contains($0.id) }.count - replaced, 0)
    }

    // MARK: Migration

    /// Construit le journal à partir de l'ancien format (un total par jour).
    ///
    /// - Parameters:
    ///   - history: contenu de historyEntries.json.
    ///   - pendingDay: journée du total en cours stocké dans UserDefaults
    ///     (`currentMl`), qui peut être plus récent que l'historique : il n'était
    ///     archivé qu'à la bascule de jour, ou par l'écriture différée.
    ///   - pendingMl: ce total.
    static func migrating(history: [HistoryEntry],
                          pendingDay: Date?,
                          pendingMl: Double,
                          defaultGoal: Double,
                          calendar: Calendar) -> IntakeLog {
        var log = IntakeLog()
        let pendingKey = pendingDay.map { dayKey(for: $0, calendar: calendar) }

        // Deux entrées pour un même jour : égales au millilitre près, elles ont
        // le même identifiant et n'en font qu'une ; différentes, ce sont
        // peut-être deux vraies journées (voyage vers l'ouest), les deux restent.
        var totals: [UUID: IntakeEvent] = [:]
        for entry in history {
            let day = legacyDay(of: entry.date, calendar: calendar)
            let key = dayKey(for: day, calendar: calendar)
            log.dailyGoals[key] = DayGoal(ml: entry.targetMl, setAt: DayGoal.unknownDate)
            // La valeur en cours fait foi sur l'entrée archivée du même jour.
            guard key != pendingKey, entry.amountMl > 0 else { continue }
            let total = aggregateEvent(on: day, amountMl: entry.amountMl, calendar: calendar)
            guard total.amountMl > (totals[total.id]?.amountMl ?? 0) else { continue }
            totals[total.id] = total
        }
        // Dans un ordre fixe : deux totaux du même midi n'en ont pas d'autre.
        for total in totals.values.sorted(by: { $0.id.uuidString < $1.id.uuidString }) { log.add(total) }

        if let pendingDay, pendingMl > 0 {
            let day = calendar.startOfDay(for: pendingDay)
            log.add(aggregateEvent(on: day, amountMl: pendingMl, calendar: calendar))
            if log.goal(on: day, calendar: calendar) == nil {
                log.setGoal(defaultGoal, on: day, calendar: calendar, setAt: DayGoal.unknownDate)
            }
        }
        return log
    }

    private static func aggregateEvent(on day: Date, amountMl: Double, calendar: Calendar) -> IntakeEvent {
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day
        return IntakeEvent(id: legacyAggregateID(dayKey: dayKey(for: day, calendar: calendar), amountMl: amountMl),
                           date: noon, amountMl: amountMl, isAggregate: true)
    }

    /// La v1 datait une journée de minuit, à l'heure du lieu où elle était
    /// notée. Relue plus à l'ouest, cette date tombe la veille : chaque total
    /// reculerait d'un jour et tomberait sur son voisin. Si ce n'est pas
    /// minuit ici, l'heure UTC dit le fuseau d'origine, d'Honolulu (minuit à
    /// 10 h) à Auckland l'été (minuit à 11 h, la veille).
    private static func legacyDay(of date: Date, calendar: Calendar) -> Date {
        let start = calendar.startOfDay(for: date)
        guard start != date else { return start }
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .gmt
        let parts = gregorian.dateComponents([.year, .month, .day], from: date.addingTimeInterval(13.5 * 3600))
        gregorian.timeZone = calendar.timeZone
        return gregorian.date(from: parts).map(calendar.startOfDay(for:)) ?? start
    }
}

// MARK: - Totaux v1

extension IntakeLog {
    private static let legacyIDPrefix = "48594452-4F42-8152-8000-"

    /// Le même total du même jour a partout le même identifiant : la fusion n'y
    /// voit qu'une prise. La quantité en fait partie, sinon deux appareils
    /// garderaient deux contenus sous une même fiche.
    static func legacyAggregateID(dayKey: String, amountMl: Double) -> UUID {
        let day = dayKey.filter(\.isNumber)
        return UUID(uuidString: legacyIDPrefix + String(format: "%04X", legacyMl(amountMl)) + day) ?? UUID()
    }

    private static func legacyMl(_ amountMl: Double) -> Int { Int(min(max(amountMl.rounded(), 0), 65_535)) }

    private static func hasLegacyID(_ event: IntakeEvent) -> Bool {
        event.id.uuidString.hasPrefix(legacyIDPrefix)
    }

    /// Deux copies du même total : même quantité au millilitre près, moins de
    /// douze heures d'écart (même midi, fuseaux différents compris). Deux
    /// identifiants déterministes ont déjà répondu : différents, ce sont deux
    /// totaux.
    private static func areLegacyCopies(_ lhs: IntakeEvent, _ rhs: IntakeEvent) -> Bool {
        legacyMl(lhs.amountMl) == legacyMl(rhs.amountMl)
            && abs(rhs.date.timeIntervalSince(lhs.date)) < 12 * 3600
            && !(hasLegacyID(lhs) && hasLegacyID(rhs))
    }

    /// La copie à garder : l'identifiant déterministe d'abord, puis le plus
    /// petit UUID. Jamais la quantité : à une fraction de millilitre près,
    /// deux appareils effaceraient chacun la copie de l'autre. Et un
    /// identifiant déterministe ne perd jamais, sinon une seule copie
    /// aléatoire pourrait effacer deux journées voisines.
    private static func isPreferredLegacyCopy(_ lhs: IntakeEvent, _ rhs: IntakeEvent) -> Bool {
        let (left, right) = (hasLegacyID(lhs), hasLegacyID(rhs))
        return left == right ? lhs.id.uuidString < rhs.id.uuidString : left
    }

    /// `collapseLegacyAggregates()`, si le journal d'avant est copié. Sinon
    /// rien ne change : le double se voit, et attend une prochaine occasion.
    mutating func collapseLegacyAggregates(keepingCopy: () -> Bool) -> [IntakeEvent] {
        var collapsed = self
        let losers = collapsed.collapseLegacyAggregates()
        guard !losers.isEmpty, keepingCopy() else { return [] }
        self = collapsed
        return losers
    }

    /// Le même total v1, repris par deux migrations, ne compte qu'une fois.
    /// Deux totaux différents restent tous les deux, même sous le même midi :
    /// ce peut être deux vraies journées (voyage, copie migrée dans un autre
    /// fuseau) ou deux Mac. Un double visible vaut mieux qu'une journée
    /// effacée. Les vraies prises ne sont jamais touchées.
    /// - Returns: les totaux retirés.
    @discardableResult
    mutating func collapseLegacyAggregates() -> [IntakeEvent] {
        var losers: [IntakeEvent] = []
        for copies in Dictionary(grouping: events.filter(\.isAggregate), by: { Self.legacyMl($0.amountMl) }).values
        where copies.count > 1 {
            var kept: [IntakeEvent] = []
            for event in copies.sorted(by: Self.isPreferredLegacyCopy) {
                if kept.contains(where: { Self.areLegacyCopies($0, event) }) {
                    losers.append(event)
                } else {
                    kept.append(event)
                }
            }
        }
        // Datée du total : tous les appareils posent la même pierre tombale.
        // `remove` la repousse à `restoredAt` si le total avait été restauré.
        for loser in losers { remove(id: loser.id, at: loser.date.wholeSeconds) }
        return losers
    }
}
