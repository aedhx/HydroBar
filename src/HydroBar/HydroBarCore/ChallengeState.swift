//
//  ChallengeState.swift
//  HydroBar
//
//  Codage des réglages synchronisés des défis (spec Santé § 6.2) :
//  `challengeActive` = `{"id":…,"start":"yyyy-MM-dd"}` ou vide,
//  `challengeHistory` = tableau de `{"id","end","days"}`, 20 au plus.
//  Dernier écrit gagne, comme les autres réglages.
//

import Foundation

struct ActiveChallenge: Codable, Equatable {
    static let key = "challengeActive"

    let id: ChallengeID
    /// Premier jour, `yyyy-MM-dd` dans le calendrier local.
    let start: String

    init(id: ChallengeID, start: Date, calendar: Calendar) {
        self.id = id
        self.start = IntakeLog.dayKey(for: start, calendar: calendar)
    }

    /// `nil` pour une chaîne vide, illisible, ou un défi inconnu (écrit par
    /// une version plus récente).
    static func decode(_ raw: String) -> ActiveChallenge? {
        guard !raw.isEmpty, let data = raw.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(ActiveChallenge.self, from: data)
    }

    func encoded() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    func startDate(calendar: Calendar) -> Date? {
        DayPlan.date(fromKey: start, calendar: calendar)
    }
}

/// Un défi réussi. L'identifiant reste une chaîne : une ligne venue d'une
/// version plus récente, au défi inconnu ici, n'est pas perdue en réécrivant.
struct ChallengeRecord: Codable, Equatable {
    let id: String
    /// Dernier jour de la semaine, `yyyy-MM-dd`.
    let end: String
    let days: Int
}

enum ChallengeHistory {
    static let key = "challengeHistory"
    static let limit = 20

    static func decode(_ raw: String) -> [ChallengeRecord] {
        guard let data = raw.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([ChallengeRecord].self, from: data)) ?? []
    }

    static func encode(_ records: [ChallengeRecord]) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(records)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
    }

    /// Ajoute une réussite, sans doublon (même défi, même fin), en gardant
    /// les 20 dernières.
    static func appending(_ record: ChallengeRecord, to records: [ChallengeRecord]) -> [ChallengeRecord] {
        guard !records.contains(where: { $0.id == record.id && $0.end == record.end }) else { return records }
        return Array((records + [record]).suffix(limit))
    }

    static func successCount(of id: ChallengeID, in records: [ChallengeRecord]) -> Int {
        records.filter { $0.id == id.rawValue }.count
    }
}
