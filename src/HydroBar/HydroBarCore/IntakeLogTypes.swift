//
//  IntakeLogTypes.swift
//  HydroBar
//
//  Petits types autour du journal des prises : objectif du jour, résultats de
//  fusion, compte des prises sautées à la lecture.
//

import Foundation

// MARK: - Objectif du jour

struct DayGoal: Codable, Equatable {
    var ml: Double
    /// Date du réglage : entre deux appareils, le plus récent gagne.
    var setAt: Date

    /// Date d'un objectif v2, qui n'en avait pas : plus ancienne que tout réglage réel.
    static let unknownDate = Date(timeIntervalSince1970: 0)

    init(ml: Double, setAt: Date) {
        self.ml = ml
        self.setAt = setAt
    }

    private enum CodingKeys: String, CodingKey { case ml, setAt }

    /// Accepte le v2 (`2200`) comme le v3 (`{ "ml": 2200, "setAt": … }`).
    init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(), let ml = try? single.decode(Double.self) {
            self.init(ml: ml, setAt: Self.unknownDate)
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(ml: try container.decode(Double.self, forKey: .ml),
                  setAt: try container.decodeIfPresent(Date.self, forKey: .setAt) ?? Self.unknownDate)
    }

    /// `true` si `self` doit remplacer `other` : le plus récent, et à égalité
    /// de date le plus grand, pour que deux appareils tranchent pareil.
    func wins(over other: DayGoal) -> Bool {
        setAt != other.setAt ? setAt > other.setAt : ml > other.ml
    }
}

// MARK: - Résultats de fusion

enum MergeOutcome: Equatable {
    /// La valeur reçue remplace la valeur locale.
    case tookIncoming
    /// La valeur locale est plus récente : l'autre côté est en retard.
    case keptLocal
    case identical
}

struct IntakeMergeResult: Equatable {
    /// Le journal local a changé.
    var changed = false
    /// Prise qui apparaît ici (nouvelle, ou restaurée ailleurs).
    var added: IntakeEvent?
    /// L'autre côté a un état plus ancien que le nôtre : à lui renvoyer.
    var remoteIsStale = false
}

// MARK: - Dernière prise

extension Sequence where Element == IntakeEvent {
    /// La vraie prise la plus récente, dans n'importe quel ordre : ni total
    /// repris de l'ancien format, ni date à venir (horloge reculée, ou en
    /// avance sur l'autre appareil).
    func latestIntakeDate(notAfter now: Date) -> Date? {
        lazy.filter { !$0.isAggregate && $0.date <= now }.map(\.date).max()
    }
}

// MARK: - Lecture prise par prise

extension CodingUserInfoKey {
    /// Présent : une prise mal formée est comptée et sautée au lieu de faire
    /// échouer tout le journal. Réservé au fichier de l'app ; un import reste strict.
    static let lossyIntakes = CodingUserInfoKey(rawValue: "hydrobar.lossyIntakes")!
}

/// Compte les prises sautées pendant une lecture.
final class LossyIntakeReport {
    var skipped = 0
}
