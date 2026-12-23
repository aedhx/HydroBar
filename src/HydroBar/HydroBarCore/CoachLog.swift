//
//  CoachLog.swift
//  HydroBar
//
//  Ce que le coach retient de ses conseils (réglage synchronisé `coachLog`) :
//  un refus vaut sur tous les appareils. Ignorer n'est pas refuser : un
//  conseil laissé à l'écran ne note rien. Pur.
//

import Foundation

/// `{"advice":{"dip":{"accepted":"yyyy-MM-dd","dismissed":"yyyy-MM-dd","refusals":Int}}}`
struct CoachLog: Codable, Equatable {
    static let key = "coachLog"
    /// Refus de suite qui arrêtent un conseil.
    static let refusalsToStop = 3
    /// Un conseil refusé ne revient pas avant ce nombre de jours.
    static let daysAfterRefusal = 7

    private struct Entry: Codable, Equatable {
        /// Derniers jours d'acceptation et de refus (`DayKey`).
        var accepted: String?
        var dismissed: String?
        /// Refus de suite, plafonnés à `refusalsToStop`.
        var refusals = 0

        private enum CodingKeys: String, CodingKey { case accepted, dismissed, refusals }

        init() {}

        /// Un champ illisible ne fait perdre que lui.
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            accepted = Self.day(in: container, .accepted)
            dismissed = Self.day(in: container, .dismissed)
            let count = (try? container.decodeIfPresent(Int.self, forKey: .refusals)) ?? 0
            refusals = min(max(count, 0), CoachLog.refusalsToStop)
        }

        private static func day(in container: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys) -> String? {
            guard let day = try? container.decodeIfPresent(String.self, forKey: key),
                  DayKey.date(from: day, calendar: Calendar(identifier: .gregorian)) != nil else { return nil }
            return day
        }
    }

    private struct LossyEntry: Decodable {
        let entry: Entry?
        init(from decoder: Decoder) throws { entry = try? Entry(from: decoder) }
    }

    /// Par `CoachAdviceKind.rawValue`. Un conseil inconnu, noté par une version
    /// plus récente, est gardé : réécrire le journal ne l'efface pas ailleurs.
    private var advice: [String: Entry] = [:]

    init() {}

    private enum CodingKeys: String, CodingKey { case advice }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        advice = (try container.decodeIfPresent([String: LossyEntry].self, forKey: .advice) ?? [:]).compactMapValues(\.entry)
    }

    /// Illisible : journal vide.
    static func decode(_ raw: String) -> CoachLog {
        (try? JSONDecoder().decode(CoachLog.self, from: Data(raw.utf8))) ?? CoachLog()
    }

    /// Clés triées : la synchro compare des valeurs JSON.
    func encoded() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    // MARK: Écriture

    /// Accepté : il ne revient pas ce jour-là, et le compte des refus repart de zéro.
    mutating func noteAccepted(_ kind: CoachAdviceKind, day: String) {
        var entry = self[kind]
        entry.accepted = day
        entry.refusals = 0
        advice[kind.rawValue] = entry
    }

    /// Un jour ne compte qu'un refus, même noté deux fois.
    mutating func noteDismissed(_ kind: CoachAdviceKind, day: String) {
        var entry = self[kind]
        guard entry.dismissed != day || entry.refusals == 0 else { return }
        entry.dismissed = day
        entry.refusals = min(entry.refusals + 1, Self.refusalsToStop)
        advice[kind.rawValue] = entry
    }

    /// Rallumé dans les réglages : le compte repart de zéro. Le délai après le
    /// dernier refus, lui, court toujours.
    mutating func resume(_ kind: CoachAdviceKind) {
        advice[kind.rawValue]?.refusals = 0
    }

    // MARK: Lecture

    private subscript(kind: CoachAdviceKind) -> Entry { advice[kind.rawValue] ?? Entry() }

    /// Trois refus de suite.
    func isStopped(_ kind: CoachAdviceKind) -> Bool { self[kind].refusals >= Self.refusalsToStop }

    func allows(_ kind: CoachAdviceKind, on date: Date, calendar: Calendar) -> Bool {
        let entry = self[kind]
        guard !isStopped(kind), entry.accepted != IntakeLog.dayKey(for: date, calendar: calendar) else { return false }
        guard let refused = entry.dismissed.flatMap({ DayKey.date(from: $0, calendar: calendar) }) else { return true }
        // Dans les deux sens : un refus daté de demain (voyage vers l'ouest)
        // compte encore, un refus daté de 2031 (horloge déréglée) non.
        return abs(DayMath.days(from: refused, to: date, calendar: calendar)) >= Self.daysAfterRefusal
    }
}
