//
//  SyncMapper.swift
//  HydroBar
//
//  Données du journal et réglages ↔ fiches neutres (spec § 5.2).
//

import Foundation

enum SyncMapper {

    // MARK: - Vers les fiches

    static func record(for event: IntakeEvent) -> SyncRecord {
        var fields: [String: SyncValue] = [
            "date": .date(event.date),
            "amountMl": .number(event.amountMl),
            "isAggregate": .number(event.isAggregate ? 1 : 0),
        ]
        if let bottle = event.bottle { fields["bottle"] = .number(Double(bottle)) }
        if let drinkID = event.drinkID { fields["drinkID"] = .string(drinkID) }
        if let factor = event.factor { fields["factor"] = .number(factor) }
        if let restoredAt = event.restoredAt { fields["restoredAt"] = .date(restoredAt) }
        return SyncRecord(kind: .intake, name: event.id.uuidString, fields: fields)
    }

    /// La fiche d'une prise supprimée : elle reste dans iCloud, réduite à sa
    /// date de suppression, pour qu'aucun appareil ne la ressuscite.
    static func tombstone(id: UUID, deletedAt: Date) -> SyncRecord {
        SyncRecord(kind: .intake, name: id.uuidString, fields: ["deletedAt": .date(deletedAt)])
    }

    static func record(for goal: DayGoal, dayKey: String) -> SyncRecord {
        SyncRecord(kind: .goal, name: dayKey, fields: ["ml": .number(goal.ml), "setAt": .date(goal.setAt)])
    }

    static func record(for drink: DrinkKind) -> SyncRecord {
        var fields: [String: SyncValue] = [
            "name": .string(drink.name),
            "symbol": .string(drink.symbol),
            "tint": .number(Double(drink.tint)),
            "factor": .number(drink.factor),
            "archived": .number(drink.archived ? 1 : 0),
            "modifiedAt": .date(drink.modifiedAt),
        ]
        // Sans trait, pas de champ : la fiche reste celle des versions précédentes.
        if !drink.traits.isEmpty { fields["traits"] = .number(Double(drink.traits.rawValue)) }
        return SyncRecord(kind: .drink, name: drink.id, fields: fields)
    }

    static func settingRecord(key: String, json: String, modifiedAt: Date) -> SyncRecord {
        SyncRecord(kind: .setting, name: key, fields: ["value": .string(json), "modifiedAt": .date(modifiedAt)])
    }

    // MARK: - Depuis les fiches

    enum Decoded: Equatable {
        case intake(IntakeEvent)
        case intakeTombstone(UUID, deletedAt: Date)
        /// Prise qui porte à la fois une suppression et une restauration : la
        /// plus récente des deux décide, à la fusion.
        case intakeOverTombstone(IntakeEvent, deletedAt: Date)
        case goal(dayKey: String, DayGoal)
        case drink(DrinkKind)
        case setting(key: String, json: String, modifiedAt: Date)
        /// Écrite par une version plus récente de HydroBar : ignorée.
        case newerSchema
        /// Champ manquant ou hors bornes : ignorée.
        case malformed
    }

    static func decode(_ record: SyncRecord) -> Decoded {
        guard record.schema <= SyncRecord.currentSchema else { return .newerSchema }
        let fields = record.fields
        switch record.kind {
        case .intake:
            return decodeIntake(record)
        case .goal:
            guard isDayKey(record.name),
                  let ml = fields["ml"]?.number, ml.isFinite, ml > 0,
                  let setAt = fields["setAt"]?.date
            else { return .malformed }
            return .goal(dayKey: record.name, DayGoal(ml: ml, setAt: setAt))
        case .drink:
            guard !DrinkCatalog.builtInIDs.contains(record.name),
                  let name = fields["name"]?.string.flatMap(DrinkCatalog.validatedName),
                  let symbol = fields["symbol"]?.string, !symbol.isEmpty,
                  let tint = fields["tint"]?.number,
                  let factor = fields["factor"]?.number, DrinkCatalog.factorRange.contains(factor),
                  let archived = fields["archived"]?.number,
                  let modifiedAt = fields["modifiedAt"]?.date
            else { return .malformed }
            let tintIndex = Int(exactly: tint).flatMap { DrinkPalette.tints.indices.contains($0) ? $0 : nil }
            // Absent (version précédente) ou illisible : aucun trait, la boisson reste.
            let rawTraits = fields["traits"]?.number.flatMap { Int(exactly: $0) } ?? 0
            return .drink(DrinkKind(id: record.name, name: name, symbol: symbol,
                                    tint: tintIndex ?? DrinkPalette.water, factor: factor,
                                    archived: archived != 0, modifiedAt: modifiedAt,
                                    traits: rawTraits > 0 ? DrinkTraits(rawValue: rawTraits) : []))
        case .setting:
            guard let json = fields["value"]?.string, let modifiedAt = fields["modifiedAt"]?.date
            else { return .malformed }
            return .setting(key: record.name, json: json, modifiedAt: modifiedAt)
        }
    }

    private static func decodeIntake(_ record: SyncRecord) -> Decoded {
        guard let id = UUID(uuidString: record.name) else { return .malformed }
        let body = intakeBody(id: id, fields: record.fields)
        if let deletedAt = record.fields["deletedAt"]?.date {
            // Une restauration ne compte qu'avec le corps de la prise.
            if let event = body, event.restoredAt != nil {
                return .intakeOverTombstone(event, deletedAt: deletedAt)
            }
            return .intakeTombstone(id, deletedAt: deletedAt)
        }
        return body.map(Decoded.intake) ?? .malformed
    }

    /// La prise décrite par les champs ; `nil` si un champ manque ou sort des bornes.
    private static func intakeBody(id: UUID, fields: [String: SyncValue]) -> IntakeEvent? {
        guard let date = fields["date"]?.date,
              let amountMl = fields["amountMl"]?.number, amountMl.isFinite, amountMl > 0
        else { return nil }
        let factor = fields["factor"]?.number
        if let factor, !DrinkCatalog.factorRange.contains(factor) { return nil }
        return IntakeEvent(id: id, date: date, amountMl: amountMl,
                           isAggregate: (fields["isAggregate"]?.number ?? 0) != 0,
                           bottle: fields["bottle"]?.number.flatMap { Int(exactly: $0) },
                           drinkID: fields["drinkID"]?.string,
                           factor: factor,
                           restoredAt: fields["restoredAt"]?.date)
    }

    static func isDayKey(_ name: String) -> Bool {
        name.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) != nil
    }

    // MARK: - Quoi envoyer

    /// Les fiches qu'un changement local met en attente d'envoi ; `nil` pour
    /// « tout » (un import peut toucher n'importe quoi).
    static func refs(for change: HydrationStore.Change, calendar: Calendar) -> [SyncRecordRef]? {
        switch change {
        case .added(let event):
            // `add` note aussi l'objectif du jour.
            return [.intake(event.id), .goal(IntakeLog.dayKey(for: event.date, calendar: calendar))]
        case .removed(let events, _), .restored(let events):
            return events.map { .intake($0.id) }
        case .merged:
            return nil
        case .goalChanged(let dayKey, _):
            return [.goal(dayKey)]
        case .drinksChanged(let drinks):
            return drinks.map { .drink($0.id) }
        }
    }

    /// Toutes les fiches de cet appareil : prises, pierres tombales, objectifs,
    /// boissons perso et réglages écrits.
    static func allRefs(in log: IntakeLog, settingKeys: [String]) -> [SyncRecordRef] {
        var refs: [SyncRecordRef] = log.events.map { .intake($0.id) }
        refs += log.deletedIDs.keys.sorted().compactMap { UUID(uuidString: $0).map(SyncRecordRef.intake) }
        refs += log.dailyGoals.keys.sorted().map(SyncRecordRef.goal)
        refs += log.customDrinks.map { .drink($0.id) }
        refs += settingKeys.sorted().map(SyncRecordRef.setting)
        return refs
    }

    /// Retrouve la fiche désignée par un `recordName` (lot à envoyer, fiche
    /// supprimée côté serveur). Ordre : réglage connu, date, boisson perso,
    /// UUID de prise.
    static func ref(forRecordName name: String, in log: IntakeLog, settingKeys: Set<String>) -> SyncRecordRef? {
        if settingKeys.contains(name) { return .setting(name) }
        if isDayKey(name) { return .goal(name) }
        if log.customDrinks.contains(where: { $0.id == name }) { return .drink(name) }
        if let id = UUID(uuidString: name) { return .intake(id) }
        return nil
    }

    /// Construit la fiche à envoyer, d'après l'état local ; `nil` si la donnée
    /// n'existe plus ici.
    static func record(for ref: SyncRecordRef, in log: IntakeLog,
                       setting: (String) -> (json: String, modifiedAt: Date)?) -> SyncRecord? {
        switch ref {
        case .intake(let id):
            if let event = log.events.first(where: { $0.id == id }) { return record(for: event) }
            if let deletedAt = log.deletedIDs[id.uuidString] { return tombstone(id: id, deletedAt: deletedAt) }
            return nil
        case .goal(let dayKey):
            return log.dayGoal(forKey: dayKey).map { record(for: $0, dayKey: dayKey) }
        case .drink(let id):
            return log.customDrinks.first { $0.id == id }.map { record(for: $0) }
        case .setting(let key):
            return setting(key).map { settingRecord(key: key, json: $0.json, modifiedAt: $0.modifiedAt) }
        }
    }
}
