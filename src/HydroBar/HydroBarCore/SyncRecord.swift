//
//  SyncRecord.swift
//  HydroBar
//
//  Fiche de synchro neutre (spec § 5.1) : ce que CloudKit stockera, sans
//  CloudKit. `HydroBarSync/RecordCodec` la convertit en `CKRecord`.
//

import Foundation

/// Valeur d'un champ. Les booléens et les entiers voyagent en nombre.
enum SyncValue: Equatable {
    case string(String)
    case number(Double)
    case date(Date)

    var string: String? {
        if case .string(let value) = self { return value }
        return nil
    }

    var number: Double? {
        if case .number(let value) = self { return value }
        return nil
    }

    var date: Date? {
        if case .date(let value) = self { return value }
        return nil
    }
}

/// Types d'enregistrement CloudKit (spec § 5.1).
enum SyncRecordKind: String, CaseIterable {
    case intake = "Intake"
    case goal = "DayGoal"
    case drink = "Drink"
    case setting = "Setting"

    /// Tous les champs que ce type peut porter, hors `schema`. Le codec efface
    /// ceux qu'une fiche n'a pas (une prise restaurée perd son `deletedAt`).
    var fieldKeys: [String] {
        switch self {
        case .intake: return ["date", "amountMl", "isAggregate", "bottle", "drinkID", "factor", "restoredAt", "deletedAt"]
        case .goal: return ["ml", "setAt"]
        // `traits` (défis « sans X ») : une version précédente ne le lit pas
        // et ne l'envoie pas, il reste donc sur le serveur.
        case .drink: return ["name", "symbol", "tint", "factor", "archived", "modifiedAt", "traits"]
        case .setting: return ["value", "modifiedAt"]
        }
    }
}

struct SyncRecord: Equatable {
    /// Champ qui porte la version du format.
    static let schemaKey = "schema"
    static let currentSchema = 3

    let kind: SyncRecordKind
    /// `recordName` : UUID de la prise, `yyyy-MM-dd`, identifiant de la
    /// boisson ou clé du réglage.
    let name: String
    var fields: [String: SyncValue]
    /// Version du format qui a écrit la fiche.
    var schema: Int

    init(kind: SyncRecordKind, name: String, fields: [String: SyncValue], schema: Int = SyncRecord.currentSchema) {
        self.kind = kind
        self.name = name
        self.fields = fields
        self.schema = schema
    }

    /// Date de la dernière modification qui compte pour la fusion.
    var modifiedAt: Date? {
        switch kind {
        case .intake:
            // Suppression et restauration : la plus récente des deux.
            let stamps = [fields["deletedAt"]?.date, fields["restoredAt"]?.date].compactMap { $0 }
            return stamps.max() ?? fields["date"]?.date
        case .goal: return fields["setAt"]?.date
        case .drink, .setting: return fields["modifiedAt"]?.date
        }
    }
}

/// Désigne une fiche à envoyer, sans la construire.
enum SyncRecordRef: Hashable {
    case intake(UUID)
    case goal(String)
    case drink(String)
    case setting(String)

    var kind: SyncRecordKind {
        switch self {
        case .intake: return .intake
        case .goal: return .goal
        case .drink: return .drink
        case .setting: return .setting
        }
    }

    var recordName: String {
        switch self {
        case .intake(let id): return id.uuidString
        case .goal(let dayKey): return dayKey
        case .drink(let id): return id
        case .setting(let key): return key
        }
    }
}
