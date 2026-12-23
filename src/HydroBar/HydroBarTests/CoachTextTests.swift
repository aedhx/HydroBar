//
//  CoachTextTests.swift
//  HydroBarTests
//
//  Les phrases du coach, du déclic et de la caféine : le contenu, les neuf
//  langues, la typographie française, et ce qui ne se dit jamais.
//

import Foundation
import Testing
@testable import HydroBar

@Suite struct CoachTextTests {
    private let paris: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
        return calendar
    }()
    private let french = Locale(identifier: "fr_FR")

    private let dip = CoachAdvice(detail: .dip(startHour: 14, endHour: 17), amountMl: 250)
    private let coffee = CoachAdvice(detail: .coffee, amountMl: nil)
    private let weakDay = CoachAdvice(detail: .weakDay(weekday: 4), amountMl: 250)

    private func fr(_ key: String) -> String? {
        SourceCatalog.value(SourceCatalog.strings(SourceCatalog.localizable), key: key, language: "fr")
    }

    // MARK: Contenu

    @Test func theMessageCarriesHoursAndDay() {
        let message = CoachText.message(dip, calendar: paris, locale: french)
        #expect(message.contains("14:00") && message.contains("17:00"))
        #expect(CoachText.message(weakDay, calendar: paris, locale: french).contains("mercredi"))
        let american = CoachText.message(dip, calendar: paris, locale: Locale(identifier: "en_US"))
        #expect(american.contains("2:00") && american.contains("5:00"))
    }

    @Test func theActionSaysTheAmountOrGotIt() {
        #expect(CoachText.action(dip) { "\(Int($0 / 10)) cl" }.contains("25 cl"))
        #expect(!CoachText.action(coffee) { _ in "25 cl" }.isEmpty)
        #expect(!CoachText.action(coffee) { _ in "25 cl" }.contains("25 cl"))
    }

    @Test func eachAdviceHasItsOwnWords() {
        #expect(Set([dip, coffee, weakDay].map(CoachText.title)).count == 3)
        #expect(Set([dip, coffee, weakDay].map { CoachText.message($0, calendar: paris, locale: french) }).count == 3)
        #expect(Set(CoachAdviceKind.allCases.map(CoachText.name)).count == 3)
    }

    @Test func caffeineSaysTheEstimateAndTheReference() {
        let coffeeOnly = CoachText.caffeine(.init(mg: 270, includesTea: false))
        let withTea = CoachText.caffeine(.init(mg: 270, includesTea: true))
        for text in [coffeeOnly, withTea] { #expect(text.contains("270") && text.contains("400")) }
        #expect(coffeeOnly != withTea)
        // Au-dessus du repère : la même phrase, aux chiffres près.
        #expect(CoachText.caffeine(.init(mg: 520, includesTea: false)) == coffeeOnly.replacingOccurrences(of: "270", with: "520"))
    }

    @Test func eachMomentHasItsSentence() {
        let sentences = HabitCue.Moment.allCases.map {
            CoachText.cueSentence(HabitCue(moment: $0, text: "abc", minuteOfDay: 480, startDay: "2026-12-01"))
        }
        #expect(Set(sentences).count == HabitCue.Moment.allCases.count)
        #expect(sentences.last?.contains("abc") == true)
        #expect(Set(HabitCue.Moment.allCases.map(CoachText.momentName)).count == HabitCue.Moment.allCases.count)
    }

    /// « Autre » reçu d'un autre appareil : son texte n'est pas venu, l'heure suffit.
    @Test func aCueWithoutItsWordsSaysTheHour() {
        let cue = HabitCue(moment: .custom, text: nil, minuteOfDay: 14 * 60 + 5, startDay: "2026-12-01")
        #expect(CoachText.cueSentence(cue, calendar: paris, locale: french).contains("14:05"))
    }

    /// L'heure s'écrit comme dans le journal du jour.
    @Test func aMorningHourKeepsItsZero() {
        #expect(CoachText.clock(8 * 60 + 5, calendar: paris, locale: french) == "08:05")
    }

    @Test func progressSaysTheKeptDays() {
        let text = CoachText.cueProgress(.init(kept: 4, of: 5))
        #expect(text.contains("4") && text.contains("5"))
        #expect(!text.contains("%"))
    }

    /// Le pluriel, dans l'app elle-même.
    @Test func progressAgreesInFrench() throws {
        let path = try #require(Bundle.main.path(forResource: "fr", ofType: "lproj"))
        let format = try #require(Bundle(path: path)).localizedString(forKey: "%lld days out of %lld", value: nil, table: nil)
        #expect(String(format: format, locale: french, 4, 5) == "4 jours sur 5")
        #expect(String(format: format, locale: french, 1, 6) == "1 jour sur 6")
    }

    // MARK: Catalogue

    @Test(.enabled(if: SourceCatalog.isReadable))
    func theFrenchSentencesAreTheOnesOfTheSpec() {
        #expect(fr("Your quiet stretch is %1$@ – %2$@. A glass now, and the evening will be easy.")
                == "Votre creux, c'est %1$@ – %2$@. Un verre maintenant, et la soirée sera tranquille.")
        #expect(fr("On %@s, you often drink less. Starting early helps.") == "Le %@, vous buvez souvent moins. Commencer tôt aide.")
        #expect(fr("Fancy a coffee? Now is a good time: later, it can disturb your sleep.")
                == "Un café vous tente\u{202F}? C'est le bon moment\u{202F}: plus tard, il peut gêner le sommeil.")
        #expect(fr("About %1$@ mg of caffeine · reference %2$@ mg") == "Environ %1$@\u{A0}mg de caféine · repère %2$@\u{A0}mg")
        #expect(fr("Up to about %1$@ mg of caffeine · reference %2$@ mg")
                == "Jusqu'à environ %1$@\u{A0}mg de caféine · repère %2$@\u{A0}mg")
        #expect(fr("When I get up, I drink a glass of water.") == "Quand je me lève, je bois un verre.")
        #expect(fr("The coach stays quiet, because you follow a doctor's advice.")
                == "Le coach se tait, car vous suivez l'avis d'un médecin.")
    }

    private static let files = ["HydroBarUI/CoachText.swift", "HydroBarUI/HabitCueCard.swift",
                                "HydroBarUI/HabitCueEditor.swift", "HydroBarUI/HabitCueEditorText.swift",
                                "HydroBarUI/HabitCueEditorMac.swift", "HydroBarUI/CoachSettingsText.swift",
                                "HydroBar/CoachCardMac.swift", "HydroBar/CoachSettingsCard.swift"]

    /// Toutes les clés des écrans du coach, relues dans les sources.
    private var keys: [String] {
        Self.files.flatMap { file -> [String] in
            SourceCatalog.source(file).matches(of: /(?:localized: |Text\()"((?:[^"\\]|\\.)*)"/).map { String($0.output.1) }
        }
        .filter { !$0.isEmpty }
        .map { $0.replacing(/\\\([^)]*\)/, with: "%lld") }
    }

    @Test(.enabled(if: SourceCatalog.isReadable))
    func everySentenceIsTranslatedAndCalm() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        #expect(keys.count > 40)
        for file in Self.files { #expect(!SourceCatalog.source(file).isEmpty, "\(file)") }
        for key in keys where !key.hasPrefix("%lld days") {
            for language in SourceCatalog.languages {
                #expect(SourceCatalog.value(strings, key: key, language: language)?.isEmpty == false, "\(key) [\(language)]")
            }
            let french = SourceCatalog.value(strings, key: key, language: "fr") ?? ""
            #expect(SourceCatalog.hasFrenchSpacing(french), "\(french)")
            #expect(!french.contains("’"), "\(french)")
            for word in ["rattrap", "en retard", "il faut", "manqué", "raté"] {
                #expect(!french.lowercased().contains(word), "\(french)")
            }
        }
    }

    /// « 10 oz », pas « 10,1 oz ».
    @Test func theExplanationShowsARoundCeiling() {
        #expect(CoachSettingsText.explanation(unit: .oz).contains("10 oz"))
        #expect(CoachSettingsText.explanation(unit: .cl).contains("30 cl"))
    }

    /// L'explication du réglage tient sur plusieurs lignes dans le code : sa clé à part.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func theExplanationIsTranslated() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        let key = "The coach looks at what you drank over the last 4 weeks, on this device, and gives one tip at a time on Today. "
            + "Never more than %@, and nothing in the last two hours of your active hours."
        for language in SourceCatalog.languages {
            #expect(SourceCatalog.value(strings, key: key, language: language)?.contains("%@") == true, "\(language)")
        }
    }

    /// Coupé depuis un autre appareil : ni raison, ni médecin.
    @Test(.enabled(if: SourceCatalog.isReadable))
    func theNeutralNoteNeverSaysWhy() {
        let strings = SourceCatalog.strings(SourceCatalog.localizable)
        for language in SourceCatalog.languages {
            let note = SourceCatalog.value(strings, key: "The coach is off.", language: language)?.lowercased() ?? "médecin"
            for word in ["médecin", "arzt", "médico", "medico", "arts", "医", "santé"] { #expect(!note.contains(word), "\(language)") }
        }
    }
}
