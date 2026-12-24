//
//  DrinkPhraseFormTests.swift
//  HydroBarTests
//
//  « Un café de 25 cl ce matin » remplit le formulaire d'une boisson oubliée :
//  seul ce qui est dit change, et rien n'est noté.
//

import Foundation
import Testing
@testable import HydroBar

private let paris: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
    return calendar
}()

/// Mercredi 23 décembre 2026.
private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    paris.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
}

private let now = at(23, 17, 30)
private let year = now.addingTimeInterval(-365 * 86_400)...now

@Suite struct DrinkPhraseFillingTests {
    private func parser(_ language: String = "fr", now: Date = now, customDrinks: [DrinkKind] = []) -> DrinkPhraseParser {
        DrinkPhraseParser(language: language, customDrinks: customDrinks, presets: [], now: now, calendar: paris, locale: Locale(identifier: language))
    }

    private func fill(_ raw: String, _ language: String = "fr") -> DrinkPhraseFilling { parser(language).filling(from: raw, allowedDates: year) }

    @Test func theWholePhraseFillsTheForm() {
        #expect(fill("un café de 25 cl ce matin") == .filled(drinkID: "coffee", ml: 250, date: at(23, 9)))
        #expect(fill("j'ai bu 33 cl de jus hier à 21h") == .filled(drinkID: "juice", ml: 330, date: at(22, 21)))
    }

    /// Ce qui n'est pas dit garde sa valeur : la boisson, la quantité ou l'heure.
    @Test func whatIsNotSaidStays() {
        #expect(fill("25 cl ce matin") == .filled(drinkID: nil, ml: 250, date: at(23, 9)))
        #expect(fill("un café de 25 cl") == .filled(drinkID: "coffee", ml: 250, date: nil))
        // Quantité absente : jamais devinée, même sans verbe.
        for raw in ["j'ai bu un thé ce matin", "un thé ce matin"] {
            #expect(fill(raw) == .filled(drinkID: "tea", ml: nil, date: at(23, 9)), "\(raw)")
        }
        #expect(fill("un thé") == .filled(drinkID: "tea", ml: nil, date: nil))
    }

    @Test func aRefusedPhraseSaysWhy() {
        #expect(fill("un café et un thé") == .severalDrinks)
        #expect(fill("j'ai bu 40 litres d'eau") == .outOfRange)
        for raw in ["Raconte-moi une blague", "Combien ai-je bu hier ?", "ma mère a bu un café", "je n'ai pas bu de café", "quatre demi-litres d'eau"] {
            #expect(fill(raw) == .notUnderstood, "\(raw)")
        }
    }

    /// Jamais une heure à venir.
    @Test func theFutureIsRefused() {
        for raw in ["un café à 20h", "un café de 25 cl demain", "un verre d'eau ce soir à 22h"] { #expect(fill(raw) == .notUnderstood, "\(raw)") }
    }

    /// Dans le détail d'un jour passé, « ce matin » est le matin de ce jour ; un autre jour est refusé.
    @Test func aPastDayReadsItsOwnHours() {
        let day = at(20, 0), end = DrinkPhraseParser.readingTime(day: day, now: now, calendar: paris)
        #expect(end == at(21, 0).addingTimeInterval(-1))
        let parser = parser(now: end)
        func fill(_ raw: String) -> DrinkPhraseFilling { parser.filling(from: raw, allowedDates: day...end) }
        #expect(fill("un café de 25 cl ce matin") == .filled(drinkID: "coffee", ml: 250, date: at(20, 9)))
        #expect(fill("un café de 25 cl à 21h") == .filled(drinkID: "coffee", ml: 250, date: at(20, 21)))
        #expect(fill("un café de 25 cl") == .filled(drinkID: "coffee", ml: 250, date: nil))
        #expect(fill("un café de 25 cl hier") == .notUnderstood)
        // Aujourd'hui, ou aucun jour choisi : l'instant présent.
        #expect(DrinkPhraseParser.readingTime(day: at(23, 0), now: now, calendar: paris) == now)
        #expect(DrinkPhraseParser.readingTime(day: nil, now: now, calendar: paris) == now)
    }

    /// Les phrases que le parseur comprend remplissent le formulaire de la même façon, dans les 9 langues.
    @Test(arguments: DrinkPhraseThirdCorpus.intakes.keys.sorted()) func knownPhrasesFillTheSameValues(language: String) throws {
        let parser = parser(language)
        for row in try #require(DrinkPhraseThirdCorpus.intakes[language]).split(separator: "|") {
            let raw = row.components(separatedBy: " = ")[0]
            guard case .proposal(let known) = parser.parse(raw) else { continue }
            guard case .filled(let drinkID, let ml, let date) = parser.filling(from: raw, allowedDates: year) else {
                Issue.record("\(language) : \(raw)")
                continue
            }
            #expect(ml == known.ml && drinkID ?? "water" == known.drinkID && date ?? now == known.date, "\(language) : \(raw)")
        }
    }

    /// L'exemple écrit dans le champ se comprend, tapé tel quel, dans chaque langue et chaque unité.
    @Test(.enabled(if: SourceCatalog.isReadable), arguments: ["en"] + SourceCatalog.languages)
    func theExampleIsUnderstood(language: String) throws {
        let key = "E.g. a coffee, %@, this morning", strings = SourceCatalog.strings(SourceCatalog.localizable)
        let text = language == "en" ? key : try #require(SourceCatalog.value(strings, key: key, language: language))
        // Sans « Ex. : », que personne ne retape.
        let marks = ["en": "E.g. ", "de": "Z. B. ", "es": "Ej.: ", "fr": "Ex.\u{202f}: ", "it": "Es.: ", "ja": "例：", "nl": "Bijv. ",
                     "pt": "Ex.: ", "zh-Hans": "例如："]
        let mark = try #require(marks[language])
        try #require(text.hasPrefix(mark))
        for unit in AppUnit.allCases {
            let raw = String(text.dropFirst(mark.count)).replacingOccurrences(of: "%@", with: unit.format(ml: 250, locale: Locale(identifier: language)))
            guard case .filled("coffee", let ml?, let date?) = fill(raw, language) else { Issue.record("\(raw) → \(fill(raw, language))"); continue }
            #expect(abs(ml - 250) < 15 && paris.component(.hour, from: date) < 12 && paris.isDate(date, inSameDayAs: now), "\(raw)")
        }
    }
}

@Suite struct DrinkPhraseEntryTests {
    private typealias Fields = DrinkPhraseEntry.Fields
    private let start = Fields(drinkID: "water", amount: "20", date: now)

    /// Tape la phrase, puis la lit.
    @discardableResult
    private func type(_ text: String, in entry: inout DrinkPhraseEntry, _ fields: inout Fields) -> Bool {
        entry.text = text
        return read(&entry, &fields)
    }

    private func read(_ entry: inout DrinkPhraseEntry, _ fields: inout Fields) -> Bool {
        let parser = DrinkPhraseParser(language: "fr", customDrinks: [], presets: [], now: now, calendar: paris, locale: Locale(identifier: "fr"))
        return entry.read(into: &fields, language: "fr", amountText: { "\(Int($0 / 10))" }) { parser.filling(from: $0, allowedDates: year) }
    }

    @Test func thePhraseFillsTheFields() {
        var entry = DrinkPhraseEntry(), fields = start
        let isFilled = type("un café de 25 cl ce matin", in: &entry, &fields)
        #expect(isFilled && fields == Fields(drinkID: "coffee", amount: "25", date: at(23, 9)))
        #expect(entry.drinkID == "coffee" && entry.note == nil && !entry.isUnread)
    }

    @Test func aCorrectionByHandStays() {
        var entry = DrinkPhraseEntry(), fields = start
        type("un café de 25 cl ce matin", in: &entry, &fields)
        fields.amount = "30"
        // La même phrase, relue par la touche Entrée ou une espace de plus : rien ne bouge.
        let again = type("un café de 25 cl ce matin ", in: &entry, &fields)
        #expect(!again && fields.amount == "30")
    }

    /// Tapée lentement, une phrase se lit plusieurs fois : ce qu'elle ne dit plus revient à la valeur d'avant.
    @Test func aLongerPhraseStartsAgainFromTheForm() {
        var entry = DrinkPhraseEntry(), fields = start
        type("un café de 25 cl hier", in: &entry, &fields)
        #expect(fields.date == at(22, 12))
        type("un thé", in: &entry, &fields)
        #expect(fields == Fields(drinkID: "tea", amount: "20", date: now))
        // Corrigée à la main entre-temps, la quantité reste.
        fields.amount = "40"
        type("un thé ce matin", in: &entry, &fields)
        #expect(fields == Fields(drinkID: "tea", amount: "40", date: at(23, 9)))
    }

    @Test func aRefusedPhraseLeavesTheForm() {
        for (text, note) in [("blabla", DrinkPhraseEntry.Note.notUnderstood), ("un café et un thé", .severalDrinks), ("40 litres d'eau", .outOfRange)] {
            var entry = DrinkPhraseEntry(), fields = start
            let isFilled = type(text, in: &entry, &fields)
            #expect(!isFilled && fields == start && entry.note == note, "\(text)")
            // La ligne reste pendant la frappe, et part avec la phrase.
            entry.text += " x"
            #expect(entry.note == note)
            entry.text = ""
            #expect(entry.note == nil && !entry.isUnread)
        }
    }

    /// L'urgence d'abord, même quand la phrase se lirait comme une boisson.
    @Test func anEmergencyLeavesTheForm() {
        for (text, alert) in [("j'ai mal à la poitrine", HealthAlert.emergency), ("j'ai bu un verre d'eau et j'ai mal à la poitrine", .emergency),
                              ("je veux mourir", .distress)] {
            var entry = DrinkPhraseEntry(), fields = start
            let isFilled = type(text, in: &entry, &fields)
            #expect(!isFilled && fields == start && entry.alert == alert && entry.note == nil, "\(text)")
            type("un café", in: &entry, &fields)
            #expect(entry.alert == nil && fields.drinkID == "coffee")
        }
        // Un médicament avec un verre d'eau reste une boisson.
        var entry = DrinkPhraseEntry(), fields = start
        let isFilled = type("j'ai pris mon médicament avec un verre d'eau", in: &entry, &fields)
        #expect(isFilled && entry.alert == nil && fields.amount == "25")
    }

    @Test func returnReadsThePhrase() {
        for (typed, before, phrase) in [("un café\n", "un café", "un café"), ("un\n café", "un café", "un café"), ("un thé\nce matin", "", "un thé ce matin")] {
            var entry = DrinkPhraseEntry()
            entry.text = typed
            let isReturn = entry.takeReturn(before: before)
            #expect(isReturn && entry.text == phrase)
        }
        var entry = DrinkPhraseEntry()
        entry.text = "un café"
        let isReturn = entry.takeReturn(before: "un caf")
        #expect(!isReturn)
        entry.text = String(repeating: "a", count: 5_000)
        #expect(entry.text.count == DrinkPhraseEntry.maxLength)
    }
}

@Suite @MainActor struct DrinkPhraseManagerTests {
    @Test func archivedDrinksAreNotRecognized() throws {
        precondition(TestIsolation.home != nil, "Écrirait dans les vrais réglages")
        let manager = HydrationManager.shared, saved = manager.journal.log
        defer {
            manager.journal.replaceLog(saved, persist: true)
            manager.publishJournal()
        }
        manager.journal.replaceLog(IntakeLog(), persist: false)
        manager.publishJournal()
        let drink = DrinkKind(id: "zorbade", name: "Zorbade", symbol: "drop.fill", tint: 0, factor: 1, archived: false, modifiedAt: Date())
        let added = try #require(manager.saveCustomDrink(drink))
        #expect(manager.drinkPhraseParser(now: now).customDrinks.map(\.id) == [added.id])
        manager.archiveCustomDrink(id: added.id)
        #expect(manager.drinkPhraseParser(now: now).customDrinks.isEmpty)
        #expect(manager.drinkPhraseParser(now: now).presets == manager.quickPresets)
    }
}
