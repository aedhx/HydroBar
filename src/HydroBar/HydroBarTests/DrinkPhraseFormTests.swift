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

    /// Le détail d'un jour passé : l'heure dite est prise telle quelle, ce jour-là.
    private func fill(_ raw: String, on day: Int, _ language: String = "fr") -> DrinkPhraseFilling {
        let shown = at(day, 0)
        let parser = DrinkPhraseParser(language: language, customDrinks: [], presets: [], now: now, calendar: paris, locale: Locale(identifier: language),
                                       shownDay: shown)
        return parser.filling(from: raw, allowedDates: shown...at(day + 1, 0).addingTimeInterval(-1))
    }

    @Test func aPastDayTakesTheHourAsSaid() {
        for (language, raw, date) in [
            ("fr", "un café à 9h", at(20, 9)), ("en", "a coffee at 9", at(20, 9)), ("de", "ein Kaffee um 9 Uhr", at(20, 9)),
            ("fr", "un café à 10h30", at(20, 10, 30)), ("fr", "un café à 21h", at(20, 21)), ("en", "a coffee at 9 pm", at(20, 21)),
            ("fr", "un café à 9h du soir", at(20, 21)), ("fr", "un café à 23h30", at(20, 23, 30)), ("fr", "un café à midi", at(20, 12, 30)),
            ("es", "un café a las 9", at(20, 9)), ("it", "un caffè alle 9", at(20, 9)), ("nl", "een koffie om 9 uur", at(20, 9)),
            ("pt", "um café às 9h", at(20, 9)), ("ja", "9時にコーヒー", at(20, 9)), ("zh-Hans", "9点喝了咖啡", at(20, 9)),
            ("fr", "un café ce matin", at(20, 9)), ("fr", "un café ce soir", at(20, 20)),
        ] {
            #expect(fill(raw, on: 20, language) == .filled(drinkID: "coffee", ml: nil, date: date), "\(raw) → \(fill(raw, on: 20, language))")
        }
        #expect(fill("un café de 25 cl", on: 20) == .filled(drinkID: "coffee", ml: 250, date: nil))
        // Aujourd'hui, la plus récente des deux heures passées.
        #expect(fill("un café à 5h") == .filled(drinkID: "coffee", ml: nil, date: at(23, 17)))
    }

    /// Un jour dit se compte depuis aujourd'hui, mercredi 23.
    @Test func aDaySaidMustBeTheDayShown() {
        #expect(fill("un café hier à 9h", on: 22) == .filled(drinkID: "coffee", ml: nil, date: at(22, 9)))
        #expect(fill("un café hier soir", on: 22) == .filled(drinkID: "coffee", ml: nil, date: at(22, 20)))
        #expect(fill("un café avant-hier à 9h", on: 21) == .filled(drinkID: "coffee", ml: nil, date: at(21, 9)))
        // Le jour seul ne dit pas l'heure : celle en place reste.
        for raw in ["un café hier", "un café il y a 1 jour"] { #expect(fill(raw, on: 22) == .filled(drinkID: "coffee", ml: nil, date: nil), "\(raw)") }
        for raw in ["un café hier à 9h", "un café hier", "un café aujourd'hui", "un café aujourd'hui à 9h", "un café avant-hier", "un café il y a 2 heures",
                    "un café il y a 20 minutes", "un café il y a 1 jour"] {
            #expect(fill(raw, on: 20) == .otherDay, "\(raw) → \(fill(raw, on: 20))")
        }
        #expect(fill("un café il y a 2 heures", on: 22) == .otherDay)
        #expect(fill("a coffee 2 hours ago", on: 22, "en") == .otherDay)
    }

    /// Un seul formulaire, une seule boisson. Un contenant ou une contenance se multiplie, comme toujours.
    @Test func countedDrinksAreSeveral() {
        for (language, raw) in [("fr", "deux cafés"), ("fr", "trois thés ce matin"), ("fr", "j'ai bu 2 cafés"), ("fr", "deux expressos"), ("en", "two coffees"),
                                ("en", "I had three teas this morning"), ("de", "zwei Kaffee"), ("es", "dos cafés"), ("it", "due caffè"),
                                ("nl", "twee koffies"), ("pt", "dois cafés")] {
            #expect(fill(raw, language) == .severalDrinks, "\(raw) → \(fill(raw, language))")
        }
        #expect(fill("deux verres de 20 cl") == .filled(drinkID: nil, ml: 400, date: nil))
        #expect(fill("deux cafés de 8 cl ce matin") == .filled(drinkID: "coffee", ml: 160, date: at(23, 9)))
        #expect(fill("un café") == .filled(drinkID: "coffee", ml: nil, date: nil))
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

    /// Boisson, quantité et heure corrigées à la main : la suite de la phrase n'y touche pas.
    @Test func whatIsCorrectedStaysWhileThePhraseGrows() {
        var entry = DrinkPhraseEntry(), fields = start
        type("un café de 25 cl ce matin", in: &entry, &fields)
        fields = Fields(drinkID: "tea", amount: "30", date: at(23, 11))
        type("un café de 25 cl ce matin avec du lait", in: &entry, &fields)
        type("un café de 25 cl ce matin au bureau", in: &entry, &fields)
        #expect(fields == Fields(drinkID: "tea", amount: "30", date: at(23, 11)))
        // La quantité dite change : elle seule est reprise.
        type("un café de 33 cl ce matin", in: &entry, &fields)
        #expect(fields == Fields(drinkID: "tea", amount: "33", date: at(23, 11)))
        // Puis l'heure, puis la boisson.
        type("un café de 33 cl à 10h", in: &entry, &fields)
        #expect(fields == Fields(drinkID: "tea", amount: "33", date: at(23, 10)))
        type("un jus de 33 cl à 10h", in: &entry, &fields)
        #expect(fields == Fields(drinkID: "juice", amount: "33", date: at(23, 10)))
    }

    /// Une phrase effacée est oubliée : la suivante, même pareille, est neuve.
    @Test func aNewPhraseSaysEverythingAgain() {
        var entry = DrinkPhraseEntry(), fields = start
        type("un café", in: &entry, &fields)
        fields.drinkID = "tea"
        type("", in: &entry, &fields)
        type("un café", in: &entry, &fields)
        #expect(fields.drinkID == "coffee")
    }

    /// Touchée pendant que la phrase attend d'être lue, une valeur reste ; ce que la phrase dit ensuite compte.
    @Test func whatIsTouchedBeforeTheReadingStays() {
        func touch(_ entry: inout DrinkPhraseEntry, _ fields: inout Fields, _ change: (inout Fields) -> Void) {
            let old = fields
            change(&fields)
            entry.notice(from: old, to: fields)
        }
        for (field, kept) in [("drink", Fields(drinkID: "tea", amount: "25", date: at(23, 9))), ("amount", Fields(drinkID: "coffee", amount: "40", date: at(23, 9))),
                              ("date", Fields(drinkID: "coffee", amount: "25", date: at(23, 11)))] {
            var entry = DrinkPhraseEntry(), fields = start
            entry.text = "un café de 25 cl ce matin"
            touch(&entry, &fields) {
                switch field {
                case "drink": $0.drinkID = "tea"
                case "amount": $0.amount = "40"
                default: $0.date = at(23, 11)
                }
            }
            let isFilled = read(&entry, &fields)
            #expect(isFilled && fields == kept, "\(field)")
            // Et elle reste ensuite, comme une correction faite après la lecture.
            type("un café de 25 cl ce matin au bureau", in: &entry, &fields)
            #expect(fields == kept, "\(field)")
        }
        // La boisson déjà choisie, touchée quand même.
        var entry = DrinkPhraseEntry(), fields = start
        entry.text = "un café"
        entry.chooseDrink()
        _ = read(&entry, &fields)
        #expect(fields.drinkID == "water")
        // Touchée, puis dite : la phrase a changé depuis.
        (entry, fields) = (DrinkPhraseEntry(), start)
        entry.text = "un café"
        touch(&entry, &fields) { $0.amount = "40" }
        type("un café de 25 cl", in: &entry, &fields)
        #expect(fields.amount == "25")
        // Une phrase déjà lue, puis changée : la quantité touchée pendant la nouvelle attente reste aussi.
        entry.text = "un café de 33 cl"
        touch(&entry, &fields) { $0.amount = "40" }
        _ = read(&entry, &fields)
        #expect(fields.amount == "40")
    }

    /// Le popover fermé n'efface que ce qu'une phrase a touché.
    @Test func aPhraseCountsAsUsed() {
        var entry = DrinkPhraseEntry(), fields = start
        entry.text = "  "
        #expect(!entry.isUsed)
        entry.text = "un café"
        #expect(entry.isUsed)
        // Effacée sans avoir été lue : rien n'a servi. Après, le formulaire garde ce qu'elle a mis.
        entry.text = ""
        #expect(!entry.isUsed)
        type("un café", in: &entry, &fields)
        entry.text = ""
        #expect(entry.isUsed)
    }

    /// La même urgence, relue : elle doit revenir à l'écran.
    @Test func everyReadingOfAnAlertCounts() {
        var entry = DrinkPhraseEntry(), fields = start
        type("j'ai mal à la poitrine", in: &entry, &fields)
        let first = entry.alertedAt
        type("j'ai mal à la poitrine depuis ce matin", in: &entry, &fields)
        #expect(first != nil && entry.alert == .emergency && entry.alertedAt != first)
    }

    // MARK: Ajouter

    @Test func addingWaitsForARereading() throws {
        var entry = DrinkPhraseEntry(), fields = start
        #expect(entry.allowsAdding())
        type("un café de 25 cl", in: &entry, &fields)
        let filled = try #require(entry.filledAt)
        #expect(!entry.allowsAdding(at: filled) && !entry.allowsAdding(at: filled.advanced(by: .milliseconds(590))))
        #expect(entry.allowsAdding(at: filled.advanced(by: .milliseconds(600))))
        // Relue sans rien changer : pas de nouvelle attente.
        type("un café de 25 cl au bureau", in: &entry, &fields)
        #expect(entry.filledAt == filled)
    }

    /// Refus, urgence, détresse : rien ne s'ajoute tant que la phrase est là et que rien n'a été choisi.
    @Test func aRefusalStopsAdding() {
        for text in ["blabla", "un café et un thé", "deux cafés", "40 litres d'eau", "j'ai mal à la poitrine", "je veux mourir"] {
            var entry = DrinkPhraseEntry(), fields = start
            type(text, in: &entry, &fields)
            #expect(!entry.allowsAdding(), "\(text)")
            entry.notice(from: fields, to: fields)
            #expect(!entry.allowsAdding())
            // La phrase effacée.
            var cleared = entry
            cleared.text = ""
            #expect(cleared.allowsAdding())
            // Une quantité choisie à la main, même remise ensuite.
            var chosen = entry
            let other = Fields(drinkID: "water", amount: "33", date: now)
            chosen.notice(from: fields, to: other)
            chosen.notice(from: other, to: fields)
            #expect(chosen.allowsAdding())
            // La même boisson, touchée.
            entry.chooseDrink()
            #expect(entry.allowsAdding())
        }
    }

    /// Coupée à 300 caractères, une phrase ne remplit rien, et l'alerte se cherche avant la coupe.
    @Test func aLongPhraseIsSearchedWhole() {
        var entry = DrinkPhraseEntry(), fields = start
        type("un café" + String(repeating: " ", count: 400) + "je veux mourir", in: &entry, &fields)
        #expect(entry.alert == .distress && fields == start && entry.text.count == DrinkPhraseEntry.maxLength)
        type("un thé" + String(repeating: " ", count: 400) + "et un café", in: &entry, &fields)
        #expect(entry.note == .notUnderstood && entry.alert == nil && fields == start)
        // Le champ est plein : ce qui se tape ensuite n'y entre pas, mais se lit.
        for letter in " je veux mourir" { type(entry.text + String(letter), in: &entry, &fields) }
        #expect(entry.alert == .distress && entry.text.count == DrinkPhraseEntry.maxLength)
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
