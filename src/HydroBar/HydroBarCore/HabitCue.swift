//
//  HabitCue.swift
//  HydroBar
//
//  Le déclic : « Quand je …, je bois un verre » (spec Coach § A3). Un moment
//  de la journée, une heure approximative, un seul à la fois. Le compte dit
//  les jours tenus, jamais les jours manqués. Réglage synchronisé `habitCue`,
//  sauf le texte libre, qui reste sur l'appareil. Pur.
//

import Foundation

struct HabitCue: Codable, Equatable {
    static let key = "habitCue"
    /// Le texte libre, sur cet appareil seulement (`DeviceOnlyKeys`) : il peut
    /// parler de santé (« je prends mes médicaments »), et rien de tel ne va
    /// dans iCloud (règle App Store 5.1.3).
    static let textKey = "habitCueText"
    static let maxTextLength = 60
    /// Un jour est tenu si une prise tombe à moins de ce nombre de minutes de l'heure choisie.
    static let toleranceMinutes = 60
    static let shownDays = 7

    enum Moment: String, CaseIterable, Codable {
        case wakeUp, breakfast, arriveWork, afterLunch, coffeeBreak, beforeMeeting, backHome, dinner, brushTeeth, afterSport, custom
    }

    var moment: Moment
    /// Seulement pour `custom`. `nil` avec `custom` : le texte est resté sur
    /// l'appareil où il a été écrit, seule l'heure est connue ici.
    var text: String?
    /// 0..<1440, à l'heure de l'horloge.
    var minuteOfDay: Int
    /// `yyyy-MM-dd` (`DayKey`).
    var startDay: String

    struct Progress: Equatable {
        let kept: Int
        let of: Int
    }

    // MARK: Jours tenus

    func isKept(on day: Date, events: [IntakeEvent], calendar: Calendar) -> Bool {
        guard let target = target(on: day, calendar: calendar) else { return false }
        return events.contains { !$0.isAggregate && abs($0.date.timeIntervalSince(target)) < Self.tolerance }
    }

    /// Les sept derniers jours qui comptent, au plus, depuis `startDay`. Un
    /// jour compte dès qu'il est tenu, sinon une fois l'heure et la tolérance
    /// passées : aujourd'hui, ou hier pour une heure proche de minuit.
    func progress(now: Date, events: [IntakeEvent], calendar: Calendar) -> Progress {
        let past = events.filter { $0.date <= now }
        var kept = 0, counted = 0, back = 0
        while counted < Self.shownDays, let day = DayMath.day(-back, after: now, calendar: calendar),
              IntakeLog.dayKey(for: day, calendar: calendar) >= startDay,
              let target = target(on: day, calendar: calendar) {
            if isKept(on: day, events: past, calendar: calendar) {
                kept += 1
                counted += 1
            } else if now >= target.addingTimeInterval(Self.tolerance) {
                counted += 1
            }
            back += 1
        }
        return Progress(kept: kept, of: counted)
    }

    private static var tolerance: TimeInterval { TimeInterval(toleranceMinutes * 60) }

    /// L'heure choisie à l'horloge de `day`. Une heure que ce jour n'a pas
    /// (minuit sauté) devient son début.
    private func target(on day: Date, calendar: Calendar) -> Date? {
        let start = calendar.startOfDay(for: day)
        guard let date = calendar.date(bySettingHour: minuteOfDay / 60, minute: minuteOfDay % 60, second: 0, of: start) else { return nil }
        return calendar.isDate(date, inSameDayAs: start) ? date : start
    }

    // MARK: Stockage

    /// Texte libre sur une ligne, sans espaces ni point final, coupé à 60
    /// caractères ; `nil` s'il ne reste rien. La phrase a sa ponctuation.
    static func cleanedText(_ raw: String?) -> String? {
        let line = (raw ?? "").components(separatedBy: .newlines).joined(separator: " ").trimmingCharacters(in: .whitespaces)
        var text = String(line.prefix(maxTextLength)).trimmingCharacters(in: .whitespaces)
        while text.hasSuffix(".") || text.hasSuffix("。") {
            text = String(text.dropLast()).trimmingCharacters(in: .whitespaces)
        }
        return text.isEmpty ? nil : text
    }

    /// Le déclic prêt à enregistrer ; `nil` s'il ne veut rien dire : moment
    /// libre sans texte, heure hors de la journée, jour de départ illisible.
    var validated: HabitCue? {
        guard isReadable else { return nil }
        var cue = self
        cue.text = moment == .custom ? Self.cleanedText(text) : nil
        return moment == .custom && cue.text == nil ? nil : cue
    }

    private var isReadable: Bool {
        (0..<1440).contains(minuteOfDay) && DayKey.date(from: startDay, calendar: Calendar(identifier: .gregorian)) != nil
    }

    /// - Parameters:
    ///   - raw: la valeur synchronisée. Illisible, ou d'un moment inconnu ici : aucun déclic.
    ///   - localText: la valeur de `textKey` sur cet appareil.
    static func decode(_ raw: String, localText: String = "") -> HabitCue? {
        guard var cue = try? JSONDecoder().decode(HabitCue.self, from: Data(raw.utf8)), cue.isReadable else { return nil }
        if cue.moment == .custom,
           let local = try? JSONDecoder().decode(LocalText.self, from: Data(localText.utf8)),
           local.minuteOfDay == cue.minuteOfDay, local.startDay == cue.startDay {
            cue.text = cleanedText(local.text)
        }
        return cue
    }

    /// La valeur synchronisée, sans le texte libre. Vide si le déclic n'est pas
    /// valide : il ne s'enregistre pas.
    func encoded() -> String {
        validated.map(Self.json) ?? ""
    }

    /// La valeur de `textKey`, à écrire avec `encoded()` ; vide sans texte libre.
    func encodedText() -> String {
        guard let cue = validated, let text = cue.text else { return "" }
        return Self.json(LocalText(minuteOfDay: cue.minuteOfDay, startDay: cue.startDay, text: text))
    }

    /// Un déclic reçu d'un autre appareil. Retiré ou remplacé là-bas, le texte
    /// libre d'ici ne sert plus : il s'efface avec lui. Toujours « Autre » et du
    /// même jour de départ, c'est le même déclic : le texte suit sa nouvelle heure.
    static func didApplyRemote(_ key: String, in defaults: UserDefaults) {
        guard key == Self.key, let localText = defaults.string(forKey: textKey) else { return }
        var kept = ""
        if var cue = decode(defaults.string(forKey: key) ?? ""), cue.moment == .custom,
           let local = try? JSONDecoder().decode(LocalText.self, from: Data(localText.utf8)), local.startDay == cue.startDay {
            cue.text = local.text
            kept = cue.encodedText()
        }
        if kept.isEmpty {
            defaults.removeObject(forKey: textKey)
        } else if kept != localText {
            defaults.set(kept, forKey: textKey)
        }
    }

    /// Clés triées : la synchro compare des valeurs JSON.
    private static func json(_ value: some Encodable) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(value)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    /// Sans `text` : aucun codage du déclic ne peut l'emporter.
    private enum CodingKeys: String, CodingKey { case moment, minuteOfDay, startDay }

    /// Le texte et le déclic auquel il appartient : un autre déclic, choisi sur
    /// l'autre appareil, ne le reprend pas.
    private struct LocalText: Codable {
        let minuteOfDay: Int
        let startDay: String
        let text: String
    }
}
