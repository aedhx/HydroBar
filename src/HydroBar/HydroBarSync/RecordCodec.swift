//
//  RecordCodec.swift
//  HydroBar
//
//  SyncRecord ↔ CKRecord (spec § 5.1). Seul ce dossier importe CloudKit.
//

import CloudKit

enum RecordCodec {
    /// La zone personnalisée de la base privée.
    static let zoneID = CKRecordZone.ID(zoneName: "HydroBar", ownerName: CKCurrentUserDefaultName)

    /// Par le nom seul : dans une base privée, il est unique et toute zone
    /// appartient à l'utilisateur. Le propriétaire peut s'écrire
    /// `CKCurrentUserDefaultName` ou par son identifiant : comparer les deux
    /// risquerait d'écarter nos propres fiches.
    static func isOurZone(_ id: CKRecordZone.ID) -> Bool {
        id.zoneName == zoneID.zoneName
    }

    static func isInOurZone(_ id: CKRecord.ID) -> Bool { isOurZone(id.zoneID) }

    static func recordID(for ref: SyncRecordRef) -> CKRecord.ID {
        CKRecord.ID(recordName: ref.recordName, zoneID: zoneID)
    }

    /// Écrit la fiche sur `base`, la dernière version connue du serveur (elle
    /// porte l'étiquette de modification qui fait refuser l'envoi si le
    /// serveur a changé entre-temps), ou sur une fiche neuve. Chaque champ du
    /// type que la fiche n'a pas est effacé : une prise restaurée ne garde pas
    /// son `deletedAt`, une pierre tombale ne garde pas le corps de la prise.
    static func encode(_ record: SyncRecord, onto base: CKRecord?) -> CKRecord {
        let reusable = base.flatMap { base in
            base.recordType == record.kind.rawValue && base.recordID.recordName == record.name ? base : nil
        }
        let ckRecord = reusable ?? CKRecord(recordType: record.kind.rawValue,
                                            recordID: CKRecord.ID(recordName: record.name, zoneID: zoneID))
        for key in record.kind.fieldKeys {
            ckRecord.setObject(record.fields[key].map(objectValue), forKey: key)
        }
        ckRecord.setObject(NSNumber(value: record.schema), forKey: SyncRecord.schemaKey)
        return ckRecord
    }

    static func decode(_ ckRecord: CKRecord) -> SyncRecord? {
        guard let kind = SyncRecordKind(rawValue: ckRecord.recordType) else { return nil }
        var fields: [String: SyncValue] = [:]
        for key in kind.fieldKeys {
            switch ckRecord.object(forKey: key) {
            case let string as String: fields[key] = .string(string)
            case let date as Date: fields[key] = .date(date)
            case let number as NSNumber: fields[key] = .number(number.doubleValue)
            default: break
            }
        }
        let schema = (ckRecord.object(forKey: SyncRecord.schemaKey) as? NSNumber)?.intValue ?? SyncRecord.currentSchema
        return SyncRecord(kind: kind, name: ckRecord.recordID.recordName, fields: fields, schema: schema)
    }

    /// Les champs système (étiquette de modification) d'une fiche, à garder
    /// pour le prochain envoi.
    static func systemFields(of record: CKRecord) -> Data {
        let archiver = NSKeyedArchiver(requiringSecureCoding: true)
        record.encodeSystemFields(with: archiver)
        archiver.finishEncoding()
        return archiver.encodedData
    }

    static func record(fromSystemFields data: Data) -> CKRecord? {
        guard let unarchiver = try? NSKeyedUnarchiver(forReadingFrom: data) else { return nil }
        unarchiver.requiresSecureCoding = true
        defer { unarchiver.finishDecoding() }
        return CKRecord(coder: unarchiver)
    }

    private static func objectValue(_ value: SyncValue) -> CKRecordValue {
        switch value {
        case .string(let string): return string as NSString
        case .number(let number): return NSNumber(value: number)
        case .date(let date): return date as NSDate
        }
    }
}
