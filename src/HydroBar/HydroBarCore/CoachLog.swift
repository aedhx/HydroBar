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
/// Ce qu'une version plus récente y ajoute (conseil, champ) est gardé tel
/// quel : réécrire le journal ici ne l'efface pas ailleurs.
struct CoachLog: Codable, Equatable {
    static let key = "coachLog"
    /// Refus de suite qui arrêtent un conseil.
    static let refusalsToStop = 3
    /// Un conseil refusé ne revient pas avant ce nombre de jours.
    static let daysAfterRefusal = 7
    /// Ni le café après « Compris » : il n'y a rien à noter, le revoir chaque
    /// jour lasserait. Les autres reviennent le lendemain.
    static let daysAfterCoffeeAccepted = 7

    private enum Field {
        static let advice = "advice", accepted = "accepted", dismissed = "dismissed", refusals = "refusals"
    }

    private struct Entry: Equatable {
        /// Derniers jours d'acceptation et de refus (`DayKey`).
        var accepted: String?
        var dismissed: String?
        /// Refus de suite, plafonnés à `refusalsToStop`.
        var refusals = 0
        /// Champs inconnus de cette version.
        var others: [String: JSONValue] = [:]

        init() {}

        /// Un champ illisible ne fait perdre que lui.
        init(_ object: [String: JSONValue]) {
            others = object
            accepted = Self.day(others.removeValue(forKey: Field.accepted))
            dismissed = Self.day(others.removeValue(forKey: Field.dismissed))
            refusals = min(max(others.removeValue(forKey: Field.refusals)?.intValue ?? 0, 0), CoachLog.refusalsToStop)
        }

        private static func day(_ value: JSONValue?) -> String? {
            guard let day = value?.stringValue,
                  DayKey.date(from: day, calendar: Calendar(identifier: .gregorian)) != nil else { return nil }
            return day
        }

        var json: JSONValue {
            var object = others
            object[Field.accepted] = accepted.map(JSONValue.string)
            object[Field.dismissed] = dismissed.map(JSONValue.string)
            object[Field.refusals] = .int(refusals)
            return .object(object)
        }
    }

    private var advice: [CoachAdviceKind: Entry] = [:]
    /// Conseils et champs du journal inconnus de cette version.
    private var otherAdvice: [String: JSONValue] = [:]
    private var others: [String: JSONValue] = [:]

    init() {}

    init(from decoder: Decoder) throws {
        others = try [String: JSONValue](from: decoder)
        for (name, value) in others.removeValue(forKey: Field.advice)?.objectValue ?? [:] {
            if let kind = CoachAdviceKind(rawValue: name) {
                advice[kind] = value.objectValue.map(Entry.init)
            } else {
                otherAdvice[name] = value
            }
        }
    }

    func encode(to encoder: Encoder) throws {
        var entries = otherAdvice
        for (kind, entry) in advice { entries[kind.rawValue] = entry.json }
        var object = others
        object[Field.advice] = .object(entries)
        try object.encode(to: encoder)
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

    /// Accepté : le compte des refus repart de zéro.
    mutating func noteAccepted(_ kind: CoachAdviceKind, day: String) {
        advice[kind, default: Entry()].accepted = day
        advice[kind]?.refusals = 0
    }

    /// Un jour ne compte qu'un refus, même noté deux fois.
    mutating func noteDismissed(_ kind: CoachAdviceKind, day: String) {
        var entry = advice[kind] ?? Entry()
        guard entry.dismissed != day else { return }
        entry.dismissed = day
        entry.refusals = min(entry.refusals + 1, Self.refusalsToStop)
        advice[kind] = entry
    }

    /// Rallumé dans les réglages : la personne le redemande, ni compte ni attente.
    mutating func resume(_ kind: CoachAdviceKind) {
        advice[kind]?.refusals = 0
        advice[kind]?.dismissed = nil
    }

    // MARK: Lecture

    /// Trois refus de suite.
    func isStopped(_ kind: CoachAdviceKind) -> Bool { (advice[kind]?.refusals ?? 0) >= Self.refusalsToStop }

    func allows(_ kind: CoachAdviceKind, on date: Date, calendar: Calendar) -> Bool {
        let today = IntakeLog.dayKey(for: date, calendar: calendar)
        guard !isStopped(kind), !hasRefusal(on: today) else { return false }
        guard let entry = advice[kind] else { return true }
        let wait = kind == .coffee ? Self.daysAfterCoffeeAccepted : 1
        return isPast(entry.accepted, by: wait, on: date, calendar: calendar)
            && isPast(entry.dismissed, by: Self.daysAfterRefusal, on: date, calendar: calendar)
    }

    /// Un refus fait taire tout le coach ce jour-là, même celui d'un conseil
    /// d'une version plus récente.
    private func hasRefusal(on day: String) -> Bool {
        advice.values.contains { $0.dismissed == day }
            || otherAdvice.values.contains { $0.objectValue?[Field.dismissed]?.stringValue == day }
    }

    /// `day` est à `days` jours au moins, dans les deux sens : un geste daté de
    /// demain (voyage vers l'ouest) compte encore, un geste daté de 2031
    /// (horloge déréglée) non.
    private func isPast(_ day: String?, by days: Int, on date: Date, calendar: Calendar) -> Bool {
        guard let noted = day.flatMap({ DayKey.date(from: $0, calendar: calendar) }) else { return true }
        return abs(DayMath.days(from: noted, to: date, calendar: calendar)) >= days
    }
}
